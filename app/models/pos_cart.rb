# frozen_string_literal: true

class PosCart
  SESSION_KEY = "pos_cart"

  attr_reader :lines, :customer_id, :coupon_code, :order_discount, :last_removed

  def initialize(session = nil)
    @session = session
    @lines = []
    @customer_id = nil
    @coupon_code = nil
    @order_discount = { type: "percent", value: 0 }
    @last_removed = nil
    load_from_session if @session.present?
  end

  def add_item(item_id, quantity = 1)
    item = Item.find_by(id: item_id)
    return false if item.nil? || !item.active?

    qty = quantity.to_d
    return false unless qty.positive? && qty == qty.round(2)

    existing = find_line(item_id)
    if existing
      existing[:quantity] += qty
    else
      @lines << build_line(item, qty)
    end

    persist!
    true
  end

  def increment(item_id)
    line = find_line(item_id)
    return false if line.nil?

    line[:quantity] += 1
    persist!
    true
  end

  def decrement(item_id)
    line = find_line(item_id)
    return false if line.nil?

    if line[:quantity].to_d > 1
      line[:quantity] -= 1
    else
      remove_item(item_id)
    end

    persist!
    true
  end

  def set_qty(item_id, quantity)
    qty = quantity.to_d
    return false if qty.positive? && qty != qty.round(2)

    if qty <= 0
      remove_item(item_id)
    else
      line = find_line(item_id)
      return false if line.nil?

      line[:quantity] = qty
    end

    persist!
    true
  end

  def remove_item(item_id)
    line = find_line(item_id)
    return false if line.nil?

    @last_removed = line.deep_dup
    @lines.delete(line)
    persist!
    true
  end

  def undo_remove
    return false if @last_removed.nil?

    @lines << @last_removed.deep_dup
    @last_removed = nil
    persist!
    true
  end

  def set_customer(customer_id)
    customer = BusinessPartner.find_by(id: customer_id, partner_type: :customer)
    return false if customer.nil?

    @customer_id = customer.id
    persist!
    true
  end

  def clear_customer
    @customer_id = nil
    persist!
  end

  def set_line_discount(item_id, type, value)
    line = find_line(item_id)
    return false if line.nil?

    val = value.to_d
    line[:line_discount] = { type: type.to_s, value: val }
    persist!
    true
  end

  def set_line_price(item_id, value)
    line = find_line(item_id)
    return false if line.nil?

    price = value.to_d
    return false if price.negative?

    line[:unit_price] = price
    persist!
    true
  end

  def set_line_total(item_id, value)
    line = find_line(item_id)
    return false if line.nil?

    total = BigDecimal(value.to_s, exception: false)
    quantity = line[:quantity].to_d
    return false if total.nil? || !total.finite? || total.negative? || !quantity.positive?

    line[:unit_price] = (total / quantity).round(2)
    persist!
    true
  end

  def set_order_discount(type, value)
    val = value.to_d
    @order_discount = { type: type.to_s, value: val }
    persist!
    true
  end

  def apply_coupon(code)
    @coupon_code = code.to_s.strip.upcase
    @coupon_code = nil if @coupon_code.blank?
    persist!
    true
  end

  def remove_coupon
    @coupon_code = nil
    persist!
  end

  def clear
    @lines = []
    @customer_id = nil
    @coupon_code = nil
    @last_removed = nil
    @order_discount = { type: "percent", value: 0 }
    persist!
  end

  def pricing
    @pricing ||= Pricing::Calculate.new(self, PosSettings.all).call
  end

  def subtotal
    pricing.subtotal
  end

  def line_discount_total
    pricing.discount
  end

  def discount
    pricing.discount
  end

  def tax
    pricing.tax
  end

  def total
    pricing.total
  end

  def empty?
    @lines.empty?
  end

  def customer
    BusinessPartner.find_by(id: @customer_id, partner_type: :customer)
  end

  def to_h
    {
      "lines" => @lines,
      "customer_id" => @customer_id,
      "coupon_code" => @coupon_code,
      "order_discount" => @order_discount,
      "last_removed" => @last_removed
    }
  end

  private

  def load_from_session
    return if @session.blank? || @session[SESSION_KEY].blank?

    payload = @session[SESSION_KEY]
    @lines = Array(payload["lines"]).map { |line| normalize_line(line) }
    @customer_id = payload["customer_id"].presence&.to_i
    @coupon_code = payload["coupon_code"].presence
    @order_discount = payload["order_discount"].presence || { type: "percent", value: 0 }
    @last_removed = payload["last_removed"].presence
  end

  def persist!
    return if @session.nil?

    @session[SESSION_KEY] = to_h
    @pricing = nil
  end

  def normalize_line(line)
    normalized = {
      item_id: line["item_id"] || line[:item_id],
      name: line["name"] || line[:name],
      sku: line["sku"] || line[:sku],
      unit_of_measure: line["unit_of_measure"] || line[:unit_of_measure],
      quantity: (line["quantity"] || line[:quantity] || 1).to_d,
      unit_price: (line["unit_price"] || line[:unit_price] || 0).to_d,
      line_discount: (line["line_discount"] || line[:line_discount] || { type: "percent", value: 0 })
    }
    normalized[:line_discount] = normalized[:line_discount].transform_keys(&:to_s)
    normalized
  end

  def find_line(item_id)
    @lines.find { |line| line[:item_id].to_i == item_id.to_i }
  end

  def build_line(item, quantity)
    inventory = item.fifo_inventory # item.inventories.order(:transaction_date, :id).last
    {
      item_id: item.id,
      name: item.name,
      sku: item.sku,
      unit_of_measure: item.unit_of_measure,
      quantity: quantity,
      unit_price: (item.effective_sale_cost(inventory) || 0).to_d,
      line_discount: { type: "percent", value: 0 }
    }
  end

  def gross_for_line(line)
    quantity = line[:quantity].to_d
    price = line[:unit_price].to_d
    quantity * price
  end

  def line_discount_for(line)
    discount = line[:line_discount] || { type: "percent", value: 0 }
    value = discount["value"].to_d
    return 0 if value.zero?

    subtotal = gross_for_line(line)

    if discount["type"].to_s == "percent"
      [subtotal * value / 100, subtotal].min.to_d
    else
      [value, subtotal].min.to_d
    end
  end

  def order_discount_total
    return 0 if @order_discount.blank? || @order_discount[:value].to_d.zero?

    if @order_discount[:type].to_s == "percent"
      (subtotal * @order_discount[:value].to_d / 100).round(2)
    else
      [@order_discount[:value].to_d, subtotal].min.round(2)
    end
  end

  def tax_for_line(line)
    tax_rate = PosSetting.value_for("default_tax_rate", 0).to_d
    return 0 if tax_rate.zero?

    net = gross_for_line(line) - line_discount_for(line)
    net = 0 if net.negative?

    prices_included = PosSetting.value_for("prices_include_tax", false)
    if prices_included
      (net * tax_rate / (100 + tax_rate)).round(2)
    else
      (net * tax_rate / 100).round(2)
    end
  end
end
