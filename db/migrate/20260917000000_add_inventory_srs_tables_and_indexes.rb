class AddInventorySrsTablesAndIndexes < ActiveRecord::Migration[8.1]
  def change
    add_index :inventories, [:item_id, :warehouse_id, :transaction_date],
      name: "index_inventories_on_item_warehouse_date"

    create_table :production_runs do |t|
      t.references :inventory, null: false, foreign_key: true
      t.decimal :quantity_consumed, precision: 12, scale: 2, null: false
      t.date :production_date, null: false
      t.string :reference_no
      t.integer :status, default: 0, null: false

      t.timestamps
    end

    create_table :production_run_outputs do |t|
      t.references :item, null: false, foreign_key: true
      t.references :production_run, null: false, foreign_key: true
      t.decimal :quantity_produced, precision: 12, scale: 3, null: false
      t.decimal :market_value_per_unit, precision: 12, scale: 2, null: false
      t.decimal :allocated_cost, precision: 12, scale: 2, null: false
      t.integer :status, default: 0, null: false

      t.timestamps
    end

    create_table :inventory_transfers do |t|
      t.references :inventory, null: false, foreign_key: true
      t.references :source_warehouse, null: false, foreign_key: { to_table: :warehouses }
      t.references :destination_warehouse, null: false, foreign_key: { to_table: :warehouses }
      t.decimal :quantity, precision: 12, scale: 3, null: false
      t.integer :status, default: 0, null: false
      t.string :reference_no
      t.string :note
      t.date :transfer_date, null: false

      t.timestamps
    end
  end
end
