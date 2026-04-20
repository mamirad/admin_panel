class CreateWarehouses < ActiveRecord::Migration[8.1]
  def change
    create_table :warehouses do |t|
      t.string :name
      t.string :code
      t.integer :warehouse_type
      t.integer :status

      t.timestamps
    end
    add_index :warehouses, :code
  end
end
