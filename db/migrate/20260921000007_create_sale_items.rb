class CreateSaleItems < ActiveRecord::Migration[8.1]
  def change
    create_table :sale_items do |t|
      t.references :sale, null: false, foreign_key: true
      t.references :product, null: false, foreign_key: { to_table: :inventories }
      t.integer :quantity, null: false
      t.decimal :unit_price, precision: 12, scale: 2, null: false
      t.decimal :unit_cost, precision: 12, scale: 2, null: false, default: 0
      t.decimal :gross_total, precision: 12, scale: 2, null: false
      t.decimal :discount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :tax_rate, precision: 5, scale: 2, null: false, default: 0
      t.decimal :tax_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :line_total, precision: 12, scale: 2, null: false
      t.timestamps
    end
  end
end
