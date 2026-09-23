class Payment < ApplicationRecord
  METHODS = { "cash" => "Cash", "jazzcash" => "JazzCash", "easypaisa" => "Easypaisa", "card" => "Card" }.freeze

  belongs_to :sale
  belongs_to :user, optional: true

  validates :payment_method, inclusion: { in: METHODS.keys }
  validates :amount, numericality: { greater_than: 0 }
end
