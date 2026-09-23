class CreateSaleDiscounts < ActiveRecord::Migration[8.1]
  def change
    create_table :sale_discounts do |t|
      t.references :sale, null: false, foreign_key: true
      t.references :sale_item, foreign_key: true, null: true
      t.string :kind, null: false
      t.string :source_type
      t.bigint :source_id
      t.string :label
      t.string :value_type
      t.decimal :value, precision: 12, scale: 2
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.timestamps
    end
  end
end
