class Inventory::PartnerLedgerPoster
  def initialize(inventory)
    @inventory = inventory
  end

  def call
    return unless @inventory.business_partner

    if @inventory.purchase?
      create_transaction(debit: 0, credit: total_amount, type: :purchase)
      create_payment_if_settled
    elsif @inventory.sale?
      create_transaction(debit: total_amount, credit: 0, type: :sale)
      create_payment_if_settled
    end
  end

  private

  def total_amount
    @inventory.quantity.to_d * (@inventory.sale? ? @inventory.unit_sale_cost.to_d : @inventory.unit_purchase_cost.to_d)
  end

  def create_payment_if_settled
    return if @inventory.credit.blank?
    return if Plutus::Account.find(@inventory.credit).name == "Accounts Payable"

    if @inventory.purchase?
      create_transaction(debit: total_amount, credit: 0, type: :payment)
    else
      create_transaction(debit: 0, credit: total_amount, type: :payment)
    end
  end

  def create_transaction(debit:, credit:, type:)
    PartnerTransaction.create!(
      business_partner: @inventory.business_partner,
      transaction_type: type,
      debit: debit,
      credit: credit,
      transaction_date: @inventory.transaction_date,
      account_id: @inventory.credit,
      reference: @inventory,
      note: @inventory.note
    )
  end
end
