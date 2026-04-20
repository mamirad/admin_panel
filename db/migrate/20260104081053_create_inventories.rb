class CreateInventories < ActiveRecord::Migration[8.1]
  def change
    create_table :inventories do |t|
      t.references :item, null: false, foreign_key: true
      t.references :warehouse, null: false, foreign_key: true
      t.integer :transaction_type
      t.integer :quantity
      t.integer :unit_purchase_cost
      t.integer :unit_sale_cost
      t.date :transaction_date
      t.string :reference_type
      t.bigint :reference_id
      t.text :note
      t.integer :approve_by
      t.integer :business_partner_id

      t.timestamps
    end
  end
end
