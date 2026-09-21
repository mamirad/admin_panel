class CreateProductionYieldRules < ActiveRecord::Migration[8.1]
  def change
    create_table :production_yield_rules do |t|
      t.references :input_item, null: false, foreign_key: { to_table: :items }
      t.references :output_item, null: false, foreign_key: { to_table: :items }
      t.decimal :expected_ratio, precision: 6, scale: 4, null: false
      t.decimal :sale_price, precision: 12, scale: 2
      t.decimal :cost, precision: 12, scale: 2
      t.integer :output_category, null: false, default: 0
      t.timestamps
    end

    add_index :production_yield_rules, [:input_item_id, :output_item_id], unique: true, name: "index_production_yield_rules_on_input_and_output"
  end
end
