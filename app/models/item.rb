class Item < ApplicationRecord
  has_many :inventories

  enum :valuation_method, %i[fifo weighted_average lifo]
  enum :unit_of_measure, %i[piece kg liter meter box]
  enum :product_kind, %i[raw_material finished_good trading_good]
  enum :status, %i[active inactive]
end
