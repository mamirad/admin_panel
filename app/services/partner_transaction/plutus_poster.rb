class PartnerTransaction::PlutusPoster
  def initialize(transaction)
    @transaction = transaction
  end

  def call
    return unless @transaction.payment?

    Plutus::Entry.create!(
      description: @transaction.note.presence || "Partner payment",
      date: @transaction.transaction_date,
      commercial_document: @transaction,
      debits: [{ account: debit_account, amount: amount }],
      credits: [{ account: credit_account, amount: amount }]
    )
  end

  private

  def amount
    @transaction.debit.positive? ? @transaction.debit : @transaction.credit
  end

  def debit_account
    @transaction.business_partner.customer? ? @transaction.account : payable_account
  end

  def credit_account
    @transaction.business_partner.customer? ? receivable_account : @transaction.account
  end

  def payable_account
    Plutus::Account.find_by!(name: "Accounts Payable")
  end

  def receivable_account
    Plutus::Account.find_by!(name: "Accounts Receivable")
  end
end