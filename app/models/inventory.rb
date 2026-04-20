class Inventory < ApplicationRecord
  include HasPlutusEntry
  belongs_to :item
  belongs_to :warehouse
  belongs_to :business_partner, optional: true
  # belongs_to :reference, polymorphic: true, optional: true
  enum :transaction_type, %i[
    purchase
    sale
    manufacturing_issue
    manufacturing_receipt
    adjustment
    transfer
  ]

  after_create :touch_plutus

  private
  attr_accessor :debit, :credit

  def touch_plutus
    total_amt = quantity * unit_purchase_cost
    credit = Plutus::Account.find(credit)
    debit = Plutus::Account.find(debit)
    entry = Plutus::Entry.new(
      description: notes,
      commercial_document: self,
      debits: [
        { account: debit, amount: total_amt }],
      credits: [
        { account: credit, amount: total_amt }])
    entry.save!
  end
end
