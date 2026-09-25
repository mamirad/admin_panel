module Sales
  class Complete
    class Error < StandardError; end

    def initialize(cart:, user:, payments:)
      @cart = cart
      @user = user
      @payments = Array(payments)
    end

    def call
      raise Error, "Cart is empty" if @cart.empty?

      pricing = @cart.pricing
      raise Error, "Coupon: #{pricing.coupon_error}" if pricing.coupon_error.present?

      received = payment_total
      total = pricing.total.to_d
      paid = [received, total].min
      change = received - paid
      cash_received = payment_amount("cash")

      raise Error, "Payment amount must not be negative" if @payments.any? { |payment| payment[:amount].to_d.negative? }
      raise Error, "Change can only be given from cash" if change > cash_received
      raise Error, "Select a customer for an unpaid or partially paid sale" if paid < total && @cart.customer.nil?

      sale = nil
      ActiveRecord::Base.transaction do
        locked_coupon = lock_coupon!(pricing)
        sale = create_sale(pricing, paid, change)
        sale_items = create_sale_items!(sale, pricing)
        create_discount_rows!(sale, sale_items, pricing)
        redeem_coupon!(sale, locked_coupon, pricing, total)
        create_payments!(sale, paid, change)
        Sales::PartnerLedgerPoster.post_sale(sale)
        Sales::Accounting.post_sale(sale)
      end

      @cart.clear
      [sale, change]
    end

    private

    def payment_total
      @payments.sum { |payment| payment[:amount].to_d }
    end

    def payment_amount(payment_method)
      @payments.select { |payment| payment[:payment_method].to_s == payment_method }.sum { |payment| payment[:amount].to_d }
    end

    def create_sale(pricing, paid, change)
      Sale.create!(
        client_uuid: SecureRandom.uuid,
        invoice_no: "PENDING-#{SecureRandom.hex(6)}",
        user: @user,
        business_partner: @cart.customer,
        status: status_for(paid, pricing.total),
        subtotal: pricing.subtotal,
        discount: pricing.discount,
        tax: pricing.tax,
        total: pricing.total,
        paid_amount: paid,
        change_given: change,
        prices_include_tax: PosSettings.fetch("prices_include_tax", false),
        coupon_code: pricing.coupon&.code,
        sold_at: Time.current
      ).tap do |record|
        record.update!(invoice_no: format("INV-%06d", record.id))
      end
    end

    def status_for(paid, total)
      return :paid if paid >= total
      return :unpaid if paid.zero?

      :partially_paid
    end

    def create_sale_items!(sale, pricing)
      pricing.lines.map do |line|
        unit_cost = deduct_stock!(line)
        SaleItem.create!(
          sale: sale,
          product: line.item,
          quantity: line.quantity,
          unit_price: line.unit_price,
          unit_cost: unit_cost,
          gross_total: line.gross_total,
          discount: line.discount,
          tax_rate: line.tax_rate,
          tax_amount: line.tax_amount,
          line_total: line.line_total
        )
      end
    end

    def deduct_stock!(line)
      remaining = line.quantity.to_d
      cost_total = 0.to_d
      # rows = Inventory.where(item_id: line.item.id).where("remaining_quantity > 0").order(:transaction_date, :id).lock.to_a
      inventory = line.item.fifo_inventory.lock!

      # rows.each do |inventory|
        # break if remaining <= 0

        deducted = [inventory.remaining_quantity.to_d, remaining].min
        inventory.update!(remaining_quantity: inventory.remaining_quantity.to_d - deducted)
        cost_total += deducted * inventory.unit_purchase_cost.to_d
        remaining -= deducted
      # end
      if remaining.positive? && !PosSettings.fetch("allow_negative_stock", false)
        available = line.item.inventories.sum(:remaining_quantity).to_d
        raise Error, "Insufficient stock for #{line.item.name}. Remaining: #{available.to_s('F')}"
      end

      return 0.to_d if line.quantity.zero?

      (cost_total / [line.quantity - remaining, 1.to_d].max).round(2)
    end

    def create_discount_rows!(sale, sale_items, pricing)
      pricing.lines.each_with_index do |line, index|
        if line.promotion_discount.positive?
          SaleDiscount.create!(sale: sale, sale_item: sale_items[index], kind: "promotion",
                               source_type: "Promotion", source_id: line.promotion&.id,
                               label: line.promotion&.name, amount: line.promotion_discount)
        end
        if line.manual_discount.positive?
          SaleDiscount.create!(sale: sale, sale_item: sale_items[index], kind: "line_manual",
                               label: "Manual line discount", value_type: line.manual_type,
                               value: line.manual_value, amount: line.manual_discount)
        end
      end

      pricing.order_discounts.each do |discount|
        SaleDiscount.create!(sale: sale, kind: discount[:kind], label: discount[:label],
                             source_type: discount[:source]&.class&.name,
                             source_id: discount[:source]&.id,
                             value_type: discount[:value_type], value: discount[:value],
                             amount: discount[:amount])
      end
    end

    def lock_coupon!(pricing)
      return unless pricing.coupon

      coupon = Coupon.lock.find(pricing.coupon.id)
      valid, error = coupon.check(order_amount: pricing.total, business_partner: @cart.customer)
      raise Error, "Coupon: #{error}" unless valid

      coupon
    end

    def redeem_coupon!(sale, coupon, pricing, total)
      return unless coupon && pricing.coupon_error.blank?

      amount = pricing.order_discounts.find { |discount| discount[:kind] == "coupon" }&.fetch(:amount, 0) || 0
      CouponRedemption.create!(coupon: coupon, sale: sale, business_partner: @cart.customer, amount: amount)
      coupon.increment!(:used_count)
    end

    def create_payments!(sale, paid, change)
      cash_seen = false
      @payments.each do |raw_payment|
        amount = raw_payment[:amount].to_d
        next unless amount.positive?

        net_amount = amount
        if raw_payment[:payment_method].to_s == "cash" && !cash_seen
          net_amount -= change
          cash_seen = true
        end
        next unless net_amount.positive?

        Payment.create!(sale: sale, user: @user, payment_method: raw_payment[:payment_method],
                        amount: net_amount, reference: raw_payment[:reference])
      end
    end
  end
end