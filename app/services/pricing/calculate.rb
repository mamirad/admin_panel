require "bigdecimal"

module Pricing
  class Calculate
    Line = Struct.new(
      :item, :quantity, :unit_price, :gross_total, :promotion, :promotion_discount,
      :manual_discount, :manual_type, :manual_value, :order_share, :discount,
      :tax_rate, :tax_amount, :line_total, :stock_warning, keyword_init: true
    )
    Result = Struct.new(:lines, :subtotal, :discount, :tax, :total, :order_discounts,
                        :coupon, :coupon_error, :warnings, keyword_init: true)

    def initialize(cart, settings = PosSettings.all, additional_order_discount: 0)
      @cart = cart
      @settings = settings
      @additional_order_discount = additional_order_discount.to_d
    end

    def call
      @promotion_applied = false
      lines = build_lines
      order_discounts = []
      running = lines.sum { |line| line.gross_total - line.promotion_discount - line.manual_discount }

      order_promotions(lines, running, order_discounts)
      coupon, coupon_error, coupon_amount = coupon_discount(running)
      order_discounts << discount_row("coupon", coupon.code, coupon_amount, coupon) if coupon_amount.positive?

      manual_amount = manual_order_discount(running - order_discounts.sum { |row| row[:amount] })
      order_discounts << discount_row("order_manual", "Manual order discount", manual_amount, nil) if manual_amount.positive?
      additional_amount = [@additional_order_discount, running - order_discounts.sum { |row| row[:amount] }].min
      if additional_amount.positive?
        order_discounts << discount_row("walk_in_balance", "Walk-in balance discount", additional_amount, nil)
      end
      allocate_order_discounts(lines, order_discounts.sum { |row| row[:amount] })

      lines.each do |line|
        line.discount = line.promotion_discount + line.manual_discount + line.order_share
        net = [line.gross_total - line.discount, 0.to_d].max
        line.tax_amount = tax_for(net, line.item)
        line.line_total = @settings["prices_include_tax"] ? net : net + line.tax_amount
      end

      Result.new(
        lines: lines,
        subtotal: lines.sum(&:gross_total).round(2),
        discount: lines.sum(&:discount).round(2),
        tax: lines.sum(&:tax_amount).round(2),
        total: lines.sum(&:line_total).round(2),
        order_discounts: order_discounts,
        coupon: coupon,
        coupon_error: coupon_error,
        warnings: lines.filter_map { |line| line.stock_warning ? "#{line.item.name}: quantity exceeds available stock" : nil }
      )
    end

    private

    def build_lines
      @cart.lines.filter_map do |raw|
        item = Item.find_by(id: raw[:item_id] || raw["item_id"], status: :active)
        next unless item

        quantity = (raw[:quantity] || raw["quantity"]).to_d
        price = (raw[:unit_price] || raw["unit_price"] || item.effective_sale_cost(item.fifo_inventory) || 0).to_d
        gross = (quantity * price).round(2)
        promotion, promotion_discount = best_promotion(item, quantity, gross)
        manual = raw[:line_discount] || raw["line_discount"] || {}
        manual_type = manual[:type] || manual["type"]
        manual_value = (manual[:value] || manual["value"] || 0).to_d
        manual_discount = manual_discount(gross - promotion_discount, manual_type, manual_value)
        Line.new(item: item, quantity: quantity, unit_price: price, gross_total: gross,
                 promotion: promotion, promotion_discount: promotion_discount,
                 manual_discount: manual_discount, manual_type: manual_type,
                 manual_value: manual_value, order_share: 0.to_d,
                 discount: 0.to_d, tax_rate: item.respond_to?(:tax_rate) ? item.tax_rate.to_d : @settings["default_tax_rate"].to_d,
                 stock_warning: Inventory.available_quantity(item_id: item.id) < quantity)
      end
    end

    def best_promotion(item, quantity, gross)
      promos = Promotion.running.where(scope: %w[product category]).select do |promo|
        (promo.scope == "product" && promo.product_id == item.id) || (promo.scope == "category" && promo.category_id == item.category_id)
      end
      applicable = promos.map { |promo| [promo, promotion_amount(promo, quantity, gross)] }.select { |_, amount| amount.positive? }
      chosen = applicable.reject { |promo, _| promo.stackable }.max_by { |promo, amount| [amount, promo.priority] }
      stackable = applicable.select { |promo, _| promo.stackable }
      amount = (chosen ? chosen[1] : 0) + stackable.sum { |_, value| value }
      @promotion_applied = true if chosen || stackable.any?
      [chosen&.first || stackable.first&.first, [amount, gross].min.to_d]
    end

    def promotion_amount(promo, quantity, gross)
      case promo.promo_type
      when "percent_off" then gross * promo.value.to_d / 100
      when "amount_off" then promo.value.to_d * quantity
      when "buy_x_get_y" then (quantity.to_i / (promo.buy_qty + promo.get_qty)) * promo.get_qty * promo.product.effective_sale_cost(promo.product.fifo_inventory).to_d
      else 0.to_d
      end.clamp(0.to_d, gross).round(2)
    end

    def order_promotions(lines, running, rows)
      promos = Promotion.running.where(scope: "order").select { |promo| promo.min_order_amount.blank? || running >= promo.min_order_amount.to_d }
      chosen = promos.reject(&:stackable).max_by { |promo| [promotion_amount(promo, 1, running), promo.priority] }
      selected = (chosen ? [chosen] : []) + promos.select(&:stackable)
      selected.each do |promo|
        amount = promotion_amount(promo, 1, running - rows.sum { |row| row[:amount] })
        if amount.positive?
          @promotion_applied = true
          rows << discount_row("promotion", promo.name, amount, promo)
        end
      end
    end

    def coupon_discount(amount)
      return [nil, nil, 0.to_d] if @cart.coupon_code.blank?

      coupon = Coupon.find_by(code: @cart.coupon_code.to_s.upcase)
      return [nil, "Coupon not found", 0.to_d] unless coupon
      valid, error = coupon.check(order_amount: amount, business_partner: @cart.customer)
      return [coupon, error, 0.to_d] unless valid
      if !@settings["coupon_stackable_with_promotions"] && @promotion_applied
        return [coupon, "Coupon cannot be combined with a promotion", 0.to_d]
      end

      value = coupon.discount_type == "percent" ? amount * coupon.value.to_d / 100 : coupon.value.to_d
      value = [value, coupon.max_discount_amount.to_d].min if coupon.max_discount_amount
      [coupon, nil, value.clamp(0.to_d, amount).round(2)]
    end

    def manual_order_discount(amount)
      discount = @cart.order_discount || {}
      manual_discount(amount, discount[:type] || discount["type"], (discount[:value] || discount["value"] || 0).to_d)
    end

    def manual_discount(amount, type, value)
      return 0.to_d if value.negative? || amount <= 0
      type.to_s == "percent" ? [amount * value / 100, amount].min : [value, amount].min
    end

    def allocate_order_discounts(lines, amount)
      base = lines.sum { |line| [line.gross_total - line.promotion_discount - line.manual_discount, 0.to_d].max }
      return if amount.zero? || base.zero?
      allocated = lines.map { |line| (amount * [line.gross_total - line.promotion_discount - line.manual_discount, 0.to_d].max / base).round(2) }
      allocated[-1] += amount - allocated.sum unless allocated.empty?
      lines.each_with_index { |line, index| line.order_share = allocated[index] }
    end

    def tax_for(net, item)
      rate = item.respond_to?(:tax_rate) ? item.tax_rate.to_d : @settings["default_tax_rate"].to_d
      return 0.to_d if rate.zero?
      @settings["prices_include_tax"] ? (net * rate / (100 + rate)).round(2) : (net * rate / 100).round(2)
    end

    def discount_row(kind, label, amount, source)
      { kind: kind, label: label, source: source, value_type: nil, value: nil, amount: amount.round(2) }
    end
  end
end