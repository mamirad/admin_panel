class PartnerTransactionsController < ApplicationController
  before_action :set_business_partner

  def index
    @transactions = @business_partner.partner_transactions.chronological
  end

  def new
    @transaction = @business_partner.partner_transactions.new(transaction_date: Date.current)
  end

  def create
    @transaction = @business_partner.partner_transactions.new(transaction_params)
    if @transaction.save
      redirect_to business_partner_partner_transactions_path(@business_partner), notice: "Payment recorded."
    else
      render :new, status: :unprocessable_entity
    end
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
end