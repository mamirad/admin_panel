module Sales
  class Complete
    class Error < StandardError; end

    def initialize(cart:, user:, payments:, discount_walk_in_balance: false)
      @cart = cart
      @user = user
      @payments = Array(payments)
      @discount_walk_in_balance = discount_walk_in_balance
    end

    def call
      raise Error, "Cart is empty" if @cart.empty?

      pricing = @cart.pricing
      raise Error, "Coupon: #{pricing.coupon_error}" if pricing.coupon_error.present?

      raise Error, "Payment amount must not be negative" if @payments.any? { |payment| payment[:amount].to_d.negative? }
      received = payment_total
      total = pricing.total.to_d
      if @discount_walk_in_balance
        raise Error, "Remaining balance discounts are only available for walk-in sales" if @cart.customer.present?

        if received.positive? && received < total
          pricing = pricing_after_walk_in_discount(pricing, received)
          total = pricing.total.to_d
        end
      end

      paid = [received, total].min
      change = received - paid
      cash_received = payment_amount("cash")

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

    def pricing_after_walk_in_discount(pricing, received)
      available_discount = pricing.lines.sum { |line| [line.gross_total - line.discount, 0.to_d].max }
      low = 0
      high = (available_discount * 100).floor

      while low < high
        cents = (low + high) / 2
        candidate = calculate_pricing_with_discount(cents / 100.to_d)
        candidate.total > received ? low = cents + 1 : high = cents
      end

      adjusted_pricing = calculate_pricing_with_discount(low / 100.to_d)
      if adjusted_pricing.total != received
        raise Error, "The remaining balance cannot be discounted to this exact payment amount"
      end

      adjusted_pricing
    end

    def calculate_pricing_with_discount(amount)
      Pricing::Calculate.new(
        @cart,
        PosSettings.all,
        additional_order_discount: amount
      ).call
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
        allocations = deduct_stock!(line)
        gross_parts = split_amount(line.gross_total, allocations, line.quantity)
        discount_parts = split_amount(line.discount, allocations, line.quantity)
        tax_parts = split_amount(line.tax_amount, allocations, line.quantity)
        total_parts = split_amount(line.line_total, allocations, line.quantity)

        allocations.each_with_index.map do |allocation, index|
          inventory = allocation[:inventory]
          SaleItem.create!(
            sale: sale,
            product: inventory,
            quantity: allocation[:quantity],
            unit_price: line.unit_price,
            unit_cost: inventory.unit_purchase_cost,
            unit_purchase_cost: inventory.unit_purchase_cost,
            unit_sale_cost: line.item.effective_sale_cost(inventory),
            gross_total: gross_parts[index],
            discount: discount_parts[index],
            tax_rate: line.tax_rate,
            tax_amount: tax_parts[index],
            line_total: total_parts[index]
          )
        end
      end
    end

    def deduct_stock!(line)
      remaining = line.quantity.to_d
      allocations = []
      inventories = Inventory.where(item_id: line.item.id)
                             .where("remaining_quantity > 0")
                             .order(:transaction_date, :id)
                             .lock
                             .to_a

      inventories.each do |inventory|
        break unless remaining.positive?

        deducted = [inventory.remaining_quantity.to_d, remaining].min
        inventory.update!(remaining_quantity: inventory.remaining_quantity.to_d - deducted)
        allocations << { inventory: inventory, quantity: deducted }
        remaining -= deducted
      end

      if remaining.positive?
        available = allocations.sum { |allocation| allocation[:quantity] }
        unless PosSettings.fetch("allow_negative_stock", false)
          raise Error, "Insufficient stock for #{line.item.name}. Remaining: #{available.to_s('F')}"
        end

        inventory = allocations.last&.fetch(:inventory) || line.item.fifo_inventory(with_positive_qty: false)
        raise Error, "No inventory batch found for #{line.item.name}" unless inventory

        unless allocations.last&.fetch(:inventory) == inventory
          allocations << { inventory: inventory, quantity: 0.to_d }
        end
        inventory.update!(remaining_quantity: inventory.remaining_quantity.to_d - remaining)
        allocations.last[:quantity] += remaining
      end

      allocations
    end

    def split_amount(amount, allocations, quantity)
      amount = amount.to_d
      allocated = 0.to_d
      allocations.each_with_index.map do |allocation, index|
        part = if index == allocations.length - 1
                 amount - allocated
               else
                 (amount * allocation[:quantity].to_d / quantity.to_d).round(2)
               end
        allocated += part
        part
      end
    end

    def split_line_amount(amount, sale_items)
      allocations = sale_items.map { |sale_item| { quantity: sale_item.quantity } }
      split_amount(amount, allocations, sale_items.sum(&:quantity))
    end

    def create_discount_rows!(sale, sale_items, pricing)
      pricing.lines.each_with_index do |line, index|
        split_line_amount(line.promotion_discount, sale_items[index]).each_with_index do |amount, item_index|
          next unless amount.positive?

          SaleDiscount.create!(sale: sale, sale_item: sale_items[index][item_index], kind: "promotion",
                               source_type: "Promotion", source_id: line.promotion&.id,
                               label: line.promotion&.name, amount: amount)
        end
        split_line_amount(line.manual_discount, sale_items[index]).each_with_index do |amount, item_index|
          next unless amount.positive?

          SaleDiscount.create!(sale: sale, sale_item: sale_items[index][item_index], kind: "line_manual",
                               label: "Manual line discount", value_type: line.manual_type,
                               value: line.manual_value, amount: amount)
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