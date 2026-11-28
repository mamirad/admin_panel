class SalesController < ApplicationController
  before_action :set_sale, only: %i[show receipt add_payment cancel update_item cancel_item]

  def index
    sales = filtered_sales
    @daily_report_date = params[:date].presence ? Date.iso8601(params[:date]) : Date.current

    respond_to do |format|
      format.html do
        @sales = sales.includes(sale_items: { product: :item })
                      .paginate(page: params[:page], per_page: 25)
        @customers = BusinessPartner.where(partner_type: :customer).order(:name)
        @items = Item.order(:name)
      end
      format.pdf do
        send_data Reports::SalesPdf.new(sales: sales).render,
          filename: "sales-#{Date.current}.pdf",
          type: "application/pdf",
          disposition: "inline",
          stream: false
      end
    end
  rescue ArgumentError
    redirect_to sales_path, alert: "Invalid date filter."
  end

  def daily_report
    begin
      report_date = params[:date].presence ? Date.iso8601(params[:date]) : Date.current
    rescue Date::Error
      return render plain: "Invalid report date.", status: :unprocessable_entity
    end

    if report_date > Date.current
      return render plain: "Future dates are not available for sales reports.", status: :unprocessable_entity
    end

    send_data Reports::DailySalesPdf.new(date: report_date).render,
              filename: "daily-sales-#{report_date.iso8601}.pdf",
              type: "application/pdf",
              disposition: "inline"
  end

  def show
    @sale = Sale.includes(:business_partner, payments: :account, sale_items: [:product, :sale_discounts]).find(params[:id])
  end

  def receipt
    @sale = Sale.includes(:business_partner, sale_items: :product).find(params[:id])
    render :receipt
  end

  def add_payment
    sale, change = Sales::AddPayment.new(sale: @sale, user: current_user, payment: payment_params).call
    respond_to do |format|
      format.html { redirect_to sale_path(sale), notice: "Payment recorded. Change: #{change}" }
      format.turbo_stream { redirect_to sale_path(sale), status: :see_other }
    end
  rescue Sales::AddPayment::Error, ActiveRecord::RecordInvalid => error
    @payment_error = error.message
    render :show, status: :unprocessable_entity
  end

  def cancel
    Sales::Cancel.new(sale: @sale, user: current_user, reason: params[:reason]).call
    redirect_to sale_path(@sale), notice: "Sale cancelled and reversed.", status: :see_other
  rescue Sales::Cancel::Error, ActiveRecord::RecordInvalid => error
    redirect_to sale_path(@sale), alert: error.message, status: :unprocessable_entity
  end

  def update_item
    sale = Sales::UpdateItem.new(sale: @sale, sale_item_id: params[:sale_item_id],
                                 quantity: params[:quantity]).call
    redirect_to sale_path(sale), notice: "Sale item quantity updated.", status: :see_other
  rescue Sales::UpdateItem::Error, ActiveRecord::RecordInvalid => error
    redirect_to sale_path(@sale), alert: error.message, status: :unprocessable_entity
  end

  def cancel_item
    sale = Sales::UpdateItem.new(sale: @sale, sale_item_id: params[:sale_item_id]).call
    redirect_to sale_path(sale), notice: "Sale item cancelled and stock restored.", status: :see_other
  rescue Sales::UpdateItem::Error, ActiveRecord::RecordInvalid => error
    redirect_to sale_path(@sale), alert: error.message, status: :unprocessable_entity
  end

  private

  def filtered_sales
    sales = Sale.includes(:business_partner).order(business_partner_id: :desc, sold_at: :desc)
    sales = sales.where("sold_at >= ?", Date.current.beginning_of_day) if params[:date].blank?
    sales = sales.where(sold_at: Date.parse(params[:date]).all_day) if params[:date].present?
    sales = sales.where(status: params[:status]) if params[:status].present?
    sales = sales.where(business_partner_id: params[:business_partner_id]) if params[:business_partner_id].present?
    sales = sales.where("LOWER(invoice_no) LIKE ?", "%#{params[:invoice].to_s.strip.downcase}%") if params[:invoice].present?
    item_ids = Array(params[:item_ids]).reject(&:blank?)
    sales = sales.joins(sale_items: { product: :item }).where(items: { id: item_ids }).distinct if item_ids.present?
    sales
  end

  def set_sale
    @sale = Sale.includes(:business_partner, payments: :account, sale_items: [:product, :sale_discounts]).find(params[:id])
  end

  def payment_params
    params.expect(payment: [:payment_method, :amount, :reference]).to_h.symbolize_keys
  end
end