module Sales
  class UpdateItem
    class Error < StandardError; end

    def initialize(sale:, sale_item_id:, quantity: nil)
      @sale = sale
      @sale_item_id = sale_item_id
      @quantity = quantity
    end

    def call
      ActiveRecord::Base.transaction do
        sale = Sale.lock.find(@sale.id)
        raise Error, "Cancelled sales cannot be edited" if sale.cancelled?

        sale_item = SaleItem.lock.find_by!(id: @sale_item_id, sale_id: sale.id)
        inventory = Inventory.lock.find(sale_item.product_id)
        old_total = sale.total.to_d

        if @quantity.nil?
          cancel_item!(sale, sale_item, inventory)
        else
          update_quantity!(sale, sale_item, inventory)
        end

        recalculate_sale!(sale)
        raise Error, "The updated total cannot be less than the amount already paid" if sale.total.to_d < sale.paid_amount.to_d

        adjust_partner_ledger!(sale, sale.total.to_d - old_total)
        reapply_accounting!(sale)
        sale
      end
    end

    private

    def update_quantity!(sale, sale_item, inventory)
      quantity = parse_quantity(@quantity)
      raise Error, "Enter a quantity greater than zero with up to two decimal places" unless quantity&.positive?

      old_quantity = sale_item.quantity.to_d
      difference = quantity - old_quantity
      adjust_inventory!(inventory, difference)

      ratio = quantity / old_quantity
      gross_total = (sale_item.unit_price.to_d * quantity).round(2)
      discount = (sale_item.discount.to_d * ratio).round(2).clamp(0.to_d, gross_total)
      net = [gross_total - discount, 0.to_d].max
      tax_rate = sale_item.tax_rate.to_d
      tax_amount = if tax_rate.zero?
                     0.to_d
                   elsif sale.prices_include_tax?
                     (net * tax_rate / (100 + tax_rate)).round(2)
                   else
                     (net * tax_rate / 100).round(2)
                   end
      line_total = sale.prices_include_tax? ? net : net + tax_amount

      sale_item.update!(quantity: quantity, gross_total: gross_total, discount: discount,
                        tax_amount: tax_amount, line_total: line_total)
      sale_item.sale_discounts.each do |discount_row|
        discount_row.update!(amount: (discount_row.amount.to_d * ratio).round(2))
      end
    end

    def cancel_item!(sale, sale_item, inventory)
      raise Error, "Use whole-sale cancellation to cancel the last item" if sale.sale_items.count <= 1

      inventory.update!(remaining_quantity: inventory.remaining_quantity.to_d + sale_item.quantity.to_d)
      sale_item.sale_discounts.destroy_all
      sale_item.destroy!
    end

    def parse_quantity(value)
      return unless value.to_s.match?(/\A\d+(?:\.\d{1,2})?\z/)

      value.to_d
    end

    def adjust_inventory!(inventory, difference)
      if difference.positive?
        raise Error, "Insufficient stock in the original inventory batch" if inventory.remaining_quantity.to_d < difference

        inventory.update!(remaining_quantity: inventory.remaining_quantity.to_d - difference)
      elsif difference.negative?
        inventory.update!(remaining_quantity: inventory.remaining_quantity.to_d - difference)
      end
    end

    def recalculate_sale!(sale)
      items = sale.sale_items.to_a
      subtotal = items.sum { |item| item.gross_total.to_d }.round(2)
      discount = items.sum { |item| item.discount.to_d }.round(2)
      tax = items.sum { |item| item.tax_amount.to_d }.round(2)
      total = items.sum { |item| item.line_total.to_d }.round(2)

      sync_order_discount_rows!(sale, discount)
      sale.update!(subtotal: subtotal, discount: discount, tax: tax, total: total,
                   status: status_for(sale.paid_amount.to_d, total))
    end

    def sync_order_discount_rows!(sale, total_discount)
      line_discounts = sale.sale_discounts.where.not(sale_item_id: nil).sum(:amount).to_d
      order_discount = [total_discount - line_discounts, 0.to_d].max
      rows = sale.sale_discounts.where(sale_item_id: nil).order(:id).to_a
      previous_total = rows.sum { |row| row.amount.to_d }

      if rows.any?
        allocations = if previous_total.positive?
                        rows.map { |row| (order_discount * row.amount.to_d / previous_total).round(2) }
                      else
                        Array.new(rows.length, 0.to_d)
                      end
        target_index = rows.each_index.max_by { |index| rows[index].amount.to_d }
        allocations[target_index] += order_discount - allocations.sum
        rows.each_with_index do |row, index|
          row.update!(amount: allocations[index])
        end
      elsif order_discount.positive?
        sale.sale_discounts.create!(kind: "order_manual", label: "Sale adjustment discount", amount: order_discount)
      end

      redemption = sale.coupon_redemption
      if redemption
        coupon_discount = sale.sale_discounts.where(kind: "coupon", sale_item_id: nil).sum(:amount)
        redemption.update!(amount: coupon_discount)
      end
    end

    def status_for(paid, total)
      return :paid if paid >= total
      return :unpaid if paid.zero?

      :partially_paid
    end

    def adjust_partner_ledger!(sale, difference)
      return if difference.zero? || !sale.business_partner&.customer?

      PartnerTransaction.create!(
        business_partner: sale.business_partner,
        transaction_type: :adjustment,
        debit: difference.positive? ? difference : 0,
        credit: difference.negative? ? -difference : 0,
        transaction_date: Date.current,
        reference: sale,
        note: "Sale item adjustment for #{sale.invoice_no}"
      )
    end

    def reapply_accounting!(sale)
      sale.plutus_entries.each do |entry|
        Plutus::Entry.create!(
          description: "Reversal of entry #{entry.id} for #{sale.invoice_no} item adjustment",
          commercial_document: sale,
          debits: entry.credit_amounts.map { |amount| { account: amount.account, amount: amount.amount } },
          credits: entry.debit_amounts.map { |amount| { account: amount.account, amount: amount.amount } }
        )
      end

      Sales::Accounting.post_sale(sale)
    end
  end
end
