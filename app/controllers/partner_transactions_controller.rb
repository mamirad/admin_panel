class PartnerTransactionsController < ApplicationController
  before_action :set_business_partner

  def index
    @transactions = @business_partner.partner_transactions.chronological
  end

  def new
    @transaction = @business_partner.partner_transactions.new(transaction_date: Date.current)
    load_outstanding_sales
  end

  def create
    @transaction = @business_partner.partner_transactions.new(transaction_params)
    if @business_partner.customer?
      return render :new, status: :unprocessable_entity unless @transaction.valid?

      unapplied_amount = Sales::AllocatePartnerPayment.new(
        business_partner: @business_partner,
        user: current_user,
        amount: @transaction.credit,
        transaction_date: @transaction.transaction_date,
        account: @transaction.account,
        note: @transaction.note,
        sale_id: params[:sale_id]
      ).call

      notice = if unapplied_amount.positive?
        "Payment recorded. #{helpers.number_to_currency(unapplied_amount, unit: 'PKR ')} was added as unapplied customer credit."
      else
        "Payment recorded and applied to outstanding sales."
      end
      redirect_to business_partner_partner_transactions_path(@business_partner), notice: notice
      return
    end

    if @transaction.save
      redirect_to business_partner_partner_transactions_path(@business_partner), notice: "Payment recorded."
    else
      render :new, status: :unprocessable_entity
    end
  rescue Sales::AllocatePartnerPayment::Error => error
    @transaction.errors.add(:base, error.message)
    load_outstanding_sales
    render :new, status: :unprocessable_entity
  end

  private

  def set_business_partner
    @business_partner = BusinessPartner.find(params[:business_partner_id])
  end

  def transaction_params
    permitted = params.expect(partner_transaction: [:amount, :transaction_date, :account_id, :note])
    amount = permitted.delete(:amount).to_d
    if @business_partner.customer?
      permitted.merge(transaction_type: :payment, debit: 0, credit: amount)
    else
      permitted.merge(transaction_type: :payment, debit: amount, credit: 0)
    end
  end

  def load_outstanding_sales
    return unless @business_partner.customer?

    @outstanding_sales = @business_partner.sales
      .where(status: %i[unpaid partially_paid])
      .where("total > paid_amount")
      .order(:sold_at, :id)
  end
end