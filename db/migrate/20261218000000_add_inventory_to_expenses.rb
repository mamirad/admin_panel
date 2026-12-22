class AddInventoryToExpenses < ActiveRecord::Migration[8.1]
  def change
    add_reference :expenses, :inventory, type: :integer, foreign_key: true
  end
end
