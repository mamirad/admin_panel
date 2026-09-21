class CreateInventories < ActiveRecord::Migration[8.1]
  def change
    create_table :inventories do |t|
      t.references :item, null: false, foreign_key: true
      t.references :warehouse, null: false, foreign_key: true
      t.integer :transaction_type, default: 0, null: false
      t.decimal :quantity, precision: 10, scale: 2, default: 0.0, null: false
      t.decimal :unit_purchase_cost, precision: 10, scale: 2, default: 0.0, null: false
      t.decimal :unit_sale_cost, precision: 10, scale: 2, default: 0.0, null: false
      t.integer :status, default: 0, null: false
      t.integer :unit_of_measure, default: 0, null: false
      t.text :description
      t.string :barcode
      t.string :batch_number
      t.date :expiry_date
      t.decimal :reorder_level, precision: 10, scale: 2, default: 0.0, null: false
      t.decimal :reorder_quantity, precision: 10, scale: 2, default: 0.0, null: false
      t.decimal :reserved_quantity, precision: 10, scale: 2, default: 0.0, null: false
      t.decimal :remaining_quantity, precision: 10, scale: 2, default: 0.0, null: false
      t.date :transaction_date, null: false
      t.string :reference_type
      t.bigint :reference_id
      t.text :note
      t.integer :approve_by
      t.integer :business_partner_id

      t.timestamps
    end
  end
end
