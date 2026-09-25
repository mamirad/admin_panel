class Item < ApplicationRecord
  has_many :inventories
  has_many :production_yield_rules_as_input, class_name: "ProductionYieldRule", foreign_key: :input_item_id, dependent: :destroy, inverse_of: :input_item
  has_many :production_yield_rules_as_output, class_name: "ProductionYieldRule", foreign_key: :output_item_id, dependent: :destroy, inverse_of: :output_item

  enum :valuation_method, %i[fifo weighted_average lifo]
  enum :unit_of_measure, %i[piece kg liter meter box]
  enum :product_kind, %i[raw_material finished_good trading_good]
  enum :status, %i[active inactive]

  def fifo_inventory(with_positive_qty: true)
    query = with_positive_qty ? inventories.where('remaining_quantity > ?', 0) : inventories
    query = query.order(:transaction_date, :id)
    query.first
  end
end
