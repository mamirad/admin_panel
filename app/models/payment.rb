class Payment < ApplicationRecord
  METHODS = { "cash" => "Cash", "jazzcash" => "JazzCash", "easypaisa" => "Easypaisa", "card" => "Card" }.freeze

  belongs_to :sale
  belongs_to :user, optional: true
  belongs_to :account, class_name: "Plutus::Account", optional: true

  validates :payment_method, presence: true
  validates :amount, numericality: { greater_than: 0 }
  validate :payment_method_or_account

  private

  def payment_method_or_account
    if account.present? && account.type != "Plutus::Asset"
      errors.add(:account, "must be an asset account")
      return
    end
    return if METHODS.key?(payment_method) || account.present?

    errors.add(:payment_method, "must be supported unless an asset account is selected")
  end
end
