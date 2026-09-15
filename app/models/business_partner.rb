class BusinessPartner < ApplicationRecord
  has_many :partner_transactions, dependent: :restrict_with_error
  has_many :inventories, dependent: :nullify

  enum :partner_type, { customer: 0, supplier: 1, other: 2 }
  enum :status, [:active, :disabled]

  validates :name, presence: true

  def balance
    partner_transactions.sum(&:signed_amount)
  end
end
