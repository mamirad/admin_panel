class Inventory < ApplicationRecord
  include HasPlutusEntry
  belongs_to :item
  belongs_to :warehouse
  belongs_to :business_partner, optional: true
  enum :transaction_type, %i[
    purchase
    sale
    manufacturing_issue
    manufacturing_receipt
    adjustment
    transfer
  ]

  attr_accessor :debit, :credit

  validates :quantity, :unit_purchase_cost, :transaction_date, :transaction_type, presence: true
  validates :quantity, :unit_purchase_cost, numericality: { greater_than: 0 }

  after_create :post_plutus_entry
  after_create :post_partner_transaction

  private

  def post_plutus_entry
    Inventory::PlutusPoster.new(self).call
  end

  def post_partner_transaction
    Inventory::PartnerLedgerPoster.new(self).call
  end
end
