class CreateProducts < ActiveRecord::Migration[8.1]
  def change
    create_table :products do |t|
      t.string :name
      t.string :sku
      t.text :detail
      t.integer :category, default: 0
      t.integer :unit_of_measure, default: 0
      t.float :cost_price
      t.float :sale_price
      t.integer :qty_on_hand
      t.integer :status, default: 0
      t.integer :tax_rate

      t.timestamps
    end
  end
end
