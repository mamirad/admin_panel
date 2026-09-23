class SaleItem < ApplicationRecord
  belongs_to :sale
  belongs_to :product, class_name: "Item"
  has_many :sale_discounts, dependent: :restrict_with_error

  validates :quantity, numericality: { greater_than: 0 }
end
