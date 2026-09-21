class ProductionYieldRule < ApplicationRecord
  belongs_to :input_item, class_name: "Item", foreign_key: :input_item_id
  belongs_to :output_item, class_name: "Item", foreign_key: :output_item_id

  enum :output_category, { main_product: 0, byproduct: 1, waste: 2 }, default: :main_product

  validates :input_item_id, :output_item_id, :expected_ratio, presence: true
  validates :expected_ratio, numericality: { greater_than: 0 }
  validates :sale_price, :cost, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true

  scope :for_input_item, ->(item) { where(input_item_id: item.id).order(:output_category, :output_item_id) }

  def quantity_for(input_quantity)
    input_quantity.to_d * expected_ratio.to_d
  end
end
