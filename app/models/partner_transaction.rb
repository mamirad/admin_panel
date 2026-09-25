class PartnerTransaction < ApplicationRecord
  include HasPlutusEntry

  belongs_to :business_partner
  belongs_to :account, class_name: "Plutus::Account", optional: true
  belongs_to :reference, polymorphic: true, optional: true

  enum :transaction_type, {
    purchase: "purchase",
    sale: "sale",
    payment: "payment",
    opening_balance: "opening_balance",
    adjustment: "adjustment"
  }

  validates :transaction_date, :transaction_type, presence: true
  validates :debit, :credit, numericality: { greater_than_or_equal_to: 0 }
  validate :exactly_one_side_has_value

  after_create :post_plutus_entry

  scope :chronological, -> { order(:transaction_date, :created_at, :id) }

  def signed_amount
    business_partner.customer? ? debit - credit : credit - debit
  end

  private

  def exactly_one_side_has_value
    return if debit.to_d.positive? ^ credit.to_d.positive?

    errors.add(:base, "exactly one of debit or credit must be greater than zero")
  end

  def post_plutus_entry
    return if payment? && account.blank?

    PartnerTransaction::PlutusPoster.new(self).call
  end
end
