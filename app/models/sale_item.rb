class SaleItem < ApplicationRecord
  belongs_to :sale
  belongs_to :product, foreign_key: :product_id, class_name: "Inventory"
  has_many :sale_discounts, dependent: :restrict_with_error

  validates :quantity, numericality: { greater_than: 0 }

  before_validation :capture_profit_snapshot, on: :create
  before_validation :recalculate_profit_snapshot, on: :update, if: :profit_inputs_changed?

  private

  def capture_profit_snapshot
    return unless product

    self.unit_purchase_cost ||= product.unit_purchase_cost
    self.unit_sale_cost ||= product.item.effective_sale_cost(product)
    self.unit_cost ||= unit_purchase_cost
    self.profit = ((unit_price.to_d - unit_purchase_cost.to_d) * quantity.to_d - discount.to_d).round(2)
  end

  def profit_inputs_changed?
    will_save_change_to_quantity? || will_save_change_to_unit_price? ||
      will_save_change_to_unit_sale_cost? || will_save_change_to_discount?
  end

  def recalculate_profit_snapshot
    self.unit_sale_cost = unit_price if will_save_change_to_unit_price?
    self.profit = ((unit_price.to_d - unit_purchase_cost.to_d) * quantity.to_d - discount.to_d).round(2)
  end
end
