class SaleDiscount < ApplicationRecord
  KINDS = %w[line_manual promotion coupon order_manual].freeze

  belongs_to :sale
  belongs_to :sale_item, optional: true

  validates :kind, inclusion: { in: KINDS }
end
