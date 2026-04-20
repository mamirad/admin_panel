class Warehouse < ApplicationRecord
  has_many :inventories

  enum :warehouse_type, %i[raw wip finished export]
  enum :status, %i[active inactive]
end
