class SupportMultiInputProductionRuns < ActiveRecord::Migration[8.1]
  def up
    add_reference :production_runs, :output_warehouse, null: false, foreign_key: { to_table: :warehouses }

    create_table :production_run_inputs do |t|
      t.references :production_run, null: false, foreign_key: true
      t.references :inventory, null: false, foreign_key: true
      t.decimal :quantity_consumed, precision: 12, scale: 3, null: false
      t.decimal :quantity_wasted, precision: 12, scale: 3, null: false, default: 0
      t.string :waste_reason
      t.timestamps
    end
    add_index :production_run_inputs, [:production_run_id, :inventory_id], unique: true, name: "index_production_run_inputs_on_run_and_inventory"

    remove_reference :production_runs, :inventory, foreign_key: true
    remove_column :production_runs, :quantity_consumed
    remove_column :production_runs, :quantity_wasted
    remove_column :production_runs, :waste_reason
  end

  def down
    drop_table :production_run_inputs

    add_reference :production_runs, :inventory, null: false, foreign_key: true
    add_column :production_runs, :quantity_consumed, :decimal, precision: 12, scale: 3, null: false
    add_column :production_runs, :quantity_wasted, :decimal, precision: 12, scale: 3, null: false, default: 0
    add_column :production_runs, :waste_reason, :string

    remove_reference :production_runs, :output_warehouse, foreign_key: { to_table: :warehouses }
  end
end
