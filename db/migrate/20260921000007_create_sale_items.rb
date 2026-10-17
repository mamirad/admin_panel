class CreateSaleItems < ActiveRecord::Migration[8.1]
  def change
    create_table :sale_items do |t|
      t.references :sale, null: false, foreign_key: true
      t.integer :product_id, null: false
      t.decimal :quantity, precision: 12, scale: 2, null: false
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
