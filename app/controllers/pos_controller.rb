class PosController < ApplicationController
  before_action :set_pos_device, only: [:bootstrap, :ping, :session, :sync]
  before_action :set_cart

  def index
    prepare_index
  end

  def category_items
    load_category_items
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace("pos-category-items", partial: "pos/category_items", locals: category_item_locals)
      end
      format.html do
        if turbo_frame_request?
          render partial: "pos/category_items", locals: category_item_locals
          return
        end

        prepare_index
        render :index
      end
    end
  end

  def current_sale
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace("pos_cart", partial: "pos/cart", locals: { cart: @cart })
      end
      format.html { redirect_to pos_path }
    end
  end

  def search
    query = params[:query].to_s.strip
    quantity = params[:quantity].presence || "1"
    amount = params[:amount]
    items = []

    if amount.present? && !valid_amount?(amount)
      render json: { items: [] }, status: :unprocessable_entity
      return
    end

    if query.length >= 3
      search_sql = "LOWER(name) LIKE :term OR LOWER(sku) LIKE :term OR sku LIKE :term"
      items = Item.where(status: :active)
                  .where(search_sql, term: "%#{query.downcase}%")
                  .order(:name)
                  .limit(8)
                  .map do |item|
                    inventory = item.fifo_inventory
                    price = item.effective_sale_cost(inventory) || 0
                    {
                      id: item.id,
                      name: item.name,
                      sku: item.sku,
                      price: price,
                      quantity: amount.present? ? quantity_for_amount(amount, price) : quantity,
                      unit_of_measure: item.unit_of_measure
                    }
                  end
    end

    render json: { items: items }
  end

  def add_item
    item_id = params[:item_id].presence || params[:product_id].presence
    amount = params[:amount]
    qty = (params[:quantity].presence || 1).to_d
    item = Item.find_by(id: item_id) || Item.find_by(sku: params[:code].to_s) || Item.find_by("LOWER(sku) = ?", params[:code].to_s.downcase)
    inventory = item&.fifo_inventory
    available_qty = item.present? ? Inventory.available_quantity(item_id: item.id).to_d : 0.to_d
    existing_quantity = item.present? ? (cart_line(item.id)&.dig(:quantity) || 0).to_d : 0.to_d

    if amount.present?
      unless valid_amount?(amount)
        flash.now[:alert] = "Enter a valid total amount."
        render_pos_update(category_id: params[:category_id])
        return
      end

      qty = quantity_for_amount(amount, item&.effective_sale_cost(inventory))
      unless qty.positive?
        flash.now[:alert] = "The amount is not enough to buy this item."
        render_pos_update(category_id: params[:category_id])
        return
      end
    end

    if !qty.positive? || qty != qty.round(3)
      flash.now[:alert] = "Enter a valid quantity with up to three decimal places."
      render_pos_update(category_id: params[:category_id])
      return
    end

    if item.blank? || inventory.blank? || available_qty <= 0 || qty + existing_quantity > available_qty
      flash.now[:alert] = "#{item&.name || 'Item'} not found or insufficient stock"
      render_pos_update(category_id: params[:category_id])
      return
    end

    @cart.add_item(item.id, qty)
    flash.now[:notice] = "Added #{item.name}"
    render_pos_update(category_id: params[:category_id])
  end

  def increment
    item_id = params[:item_id]
    line = cart_line(item_id)
    if line
      qty = line[:quantity].to_d + 1
      available_qty = Inventory.available_quantity(item_id: item_id).to_d
      if qty.to_d > available_qty
        flash.now[:alert] = "Quantity exceeds available stock."
        render_pos_update
        return
      end
    end

    @cart.increment(item_id)
    render_pos_update
  end

  def decrement
    item_id = params[:item_id]
    line = cart_line(item_id)
    if line
      qty = line[:quantity].to_d - 1
      available_qty = Inventory.available_quantity(item_id: item_id).to_d
      if qty.to_d > available_qty
        flash.now[:alert] = "Quantity remains above available stock. Decrease it further before checkout."
      end
    end

    @cart.decrement(item_id)
    render_pos_update
  end

  def set_qty
    item_id = params[:item_id]
    qty = params[:quantity]
    available_qty = Inventory.available_quantity(item_id: item_id).to_d
    if qty.to_d.positive? && qty.to_d != qty.to_d.round(3)
      flash.now[:alert] = "Enter a quantity with up to three decimal places."
      render_pos_update
      return
    end

    if qty.to_d > available_qty
      flash.now[:alert] = "Quantity exceeds available stock."
      render_pos_update
      return
    end

    unless @cart.set_qty(item_id, qty)
      flash.now[:alert] = "Enter a valid quantity."
    end
    render_pos_update
  end

  def set_line_price
    if @cart.set_line_price(params[:item_id], params[:price])
      render_pos_update
    else
      flash.now[:alert] = "Enter a valid non-negative price."
      render_pos_update(status: :unprocessable_entity)
    end
  end

  def set_line_total
    if @cart.set_line_total(params[:item_id], params[:total])
      render_pos_update
    else
      flash.now[:alert] = "Enter a valid non-negative total."
      render_pos_update(status: :unprocessable_entity)
    end
  end

  def remove_item
    @cart.remove_item(params[:item_id])
    render_pos_update
  end

  def undo_remove
    @cart.undo_remove
    render_pos_update
  end

  def set_line_discount
    @cart.set_line_discount(params[:item_id], params[:type], params[:value])
    render_pos_update
  end

  def set_order_discount
    @cart.set_order_discount(params[:type], params[:value])
    render_pos_update
  end

  def apply_coupon
    @cart.apply_coupon(params[:code])
    render_pos_update
  end

  def remove_coupon
    @cart.remove_coupon
    render_pos_update
  end

  def set_customer
    customer_id = params[:customer_id].presence
    if customer_id.present?
      @cart.set_customer(customer_id)
    else
      @cart.clear_customer
    end
    render_pos_update
  end

  def create_customer
    customer = BusinessPartner.new(
      name: params[:name],
      phone: params[:phone],
      email: params[:email],
      partner_type: :customer,
      status: :active
    )

    if customer.save && @cart.set_customer(customer.id)
      render json: { id: customer.id, name: customer.name }
    else
      render json: { errors: customer.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def checkout
    sale, change = Sales::Complete.new(
      cart: @cart,
      user: current_user,
      payments: checkout_payments,
      discount_walk_in_balance: params[:discount_walk_in_balance] == "1"
    ).call

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace("pos-screen", partial: "pos/receipt", locals: { sale: sale, change: change })
      end
      format.html { redirect_to pos_path, notice: "Sale #{sale.invoice_no} completed." }
    end
  rescue Sales::Complete::Error, ActiveRecord::RecordInvalid => error
    @checkout_error = error.message
    @total = @cart.pricing.total
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace("pos_checkout", partial: "pos/pay_modal", locals: {
          total: @total,
          error: @checkout_error,
          allow_walk_in_balance_discount: @cart.customer.nil?
        }),
               status: :unprocessable_entity
      end
      format.html { redirect_to pos_path, alert: @checkout_error, status: :unprocessable_entity }
    end
  end

  def clear
    @cart.clear
    render_pos_update
  end

  def bootstrap
    since = params[:since].present? ? parse_time(params[:since]) : nil
    products = load_products(since)
    customers = load_customers(since)
    settings = PosSetting.order(:key).pluck(:key, :value).to_h

    render json: {
      server_time: Time.current.iso8601,
      device: {
        code: @pos_device.code,
        last_invoice_seq: @pos_device.last_invoice_seq
      },
      settings: settings,
      user: {
        id: current_user.id,
        name: current_user.email.split('@').first,
        can_override_discount: true
      },
      products: products,
      deleted_product_ids: [],
      customers: customers,
      promotions: [],
      coupons: [],
      next_page: nil
    }
  end

  def ping
    @pos_device.update!(last_seen_at: Time.current)
    render json: {
      server_time: Time.current.iso8601,
      online: true,
      pending_count: @pos_device.pending_count
    }
  end

  def cart_session
    render json: {
      csrf_token: form_authenticity_token,
      user: {
        id: current_user.id,
        name: current_user.email.split('@').first
      }
    }
  end

  def sync
    render json: {
      server_time: Time.current.iso8601,
      customers: [],
      results: []
    }
  end

  private

  def prepare_index
    @page_title = "POS"
    @customers = BusinessPartner.where(partner_type: :customer).order(:name)
    @products = Item.where(status: :active).order(:name).limit(12)
    @categories = Category.order(:name)
    @show_uncategorized = Item.where(status: :active, category_id: nil).exists?
  end

  def set_cart
    @cart = PosCart.new(session)
  end

  def cart_line(item_id)
    @cart.lines.find { |line| line[:item_id].to_i == item_id.to_i }
  end

  def valid_amount?(amount)
    amount.to_s.match?(/\A\d+(?:\.\d+)?\z/) && amount.to_d.positive?
  end

  def quantity_for_amount(amount, unit_price)
    price = unit_price.to_d
    return 0.to_d unless price.positive?

    quantity_thousandths = (amount.to_d / price * 1_000).floor
    BigDecimal(quantity_thousandths.to_s) / 1_000
  end

  def checkout_payments
    Array(params[:payments]).filter_map do |payment|
      next unless payment.respond_to?(:permit)

      payment.permit(:payment_method, :amount, :reference).to_h.symbolize_keys
    end
  end

  def render_pos_update(status: :ok, category_id: nil)
    @customers ||= BusinessPartner.where(partner_type: :customer).order(:name)
    load_category_items(category_id) if category_id.present?
    respond_to do |format|
      format.turbo_stream do
        streams = [
          turbo_stream.replace("pos_cart", partial: "pos/cart", locals: { cart: @cart }),
          turbo_stream.replace("pos_actions", partial: "pos/actions", locals: { cart: @cart }),
          turbo_stream.replace("pos_customer_selector", partial: "pos/customer_selector", locals: { customers: @customers||[], cart: @cart }),
          turbo_stream.replace("pos_checkout", partial: "pos/pay_modal", locals: {
            total: @cart.pricing.total,
            error: nil,
            allow_walk_in_balance_discount: @cart.customer.nil?
          }),
          helpers.turbo_stream_toast
        ]
        streams << turbo_stream.replace("pos-category-items", partial: "pos/category_items", locals: category_item_locals) if category_id.present?
        render turbo_stream: streams, status: status
      end
      format.html do
        prepare_index
        render :index, status: status
      end
    end
  end

  def load_category_items(category_id = params[:id])
    @category = category_id.to_s == "uncategorized" ? nil : Category.find(category_id)
    scope = Item.where(status: :active)
    scope = @category ? scope.where(category: @category) : scope.where(category_id: nil)
    @category_items = scope.with_attached_image.order(:name).to_a
    inventories = Inventory.where(item_id: @category_items.map(&:id)).to_a
    @default_inventories = inventories.select { |inventory| inventory.remaining_quantity.to_d.positive? }
                                   .group_by(&:item_id)
                                   .transform_values { |rows| rows.min_by { |inventory| [inventory.transaction_date, inventory.id] } }
    @available_quantities = inventories.group_by(&:item_id)
                                       .transform_values { |rows| rows.sum(&:signed_remaining_quantity) }
  end

  def category_item_locals
    {
      category: @category,
      category_items: @category_items,
      default_inventories: @default_inventories,
      available_quantities: @available_quantities
    }
  end

  def set_pos_device
    @pos_device = PosDevice.find_or_initialize_by(code: session[:pos_device_code])
    if @pos_device.new_record?
      @pos_device.code = PosDevice.next_code
      @pos_device.name = "Browser Device"
      @pos_device.save!
      session[:pos_device_code] = @pos_device.code
    end
  end

  def parse_time(value)
    Time.iso8601(value)
  rescue ArgumentError
    nil
  end

  def load_products(since)
    scope = Item.includes(:inventories).where(status: :active)
    scope = scope.where('items.updated_at > ?', since) if since
    scope.order(:id).map do |item|
      inventory = item.fifo_inventory
      {
        id: item.id,
        name: item.name,
        sku: item.sku,
        barcode: item.sku.to_s,
        price: item.effective_sale_cost(inventory).to_f,
        tax_rate: PosSetting.value_for('default_tax_rate', 0).to_f,
        remaining_quantity: inventory&.remaining_quantity.to_f || 0.0,
        category_id: item.category_id,
        active: item.status == 'active',
        updated_at: item.updated_at.iso8601
      }
    end
  end

  def load_customers(since)
    scope = BusinessPartner.where(partner_type: :customer)
    scope = scope.where('business_partners.updated_at > ?', since) if since
    scope.order(:id).map do |partner|
      {
        id: partner.id,
        name: partner.name,
        phone: partner.phone,
        email: partner.email,
        updated_at: partner.updated_at.iso8601
      }
    end
  end
end
