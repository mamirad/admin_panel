class CreateItems < ActiveRecord::Migration[8.1]
  def change
    create_table :items do |t|
      t.string :name
      t.string :brand
      t.string :model
      t.string :sku
      t.integer :unit_of_measure
      t.integer :valuation_method
      t.integer :product_kind
      t.integer :status

      t.timestamps
    end
    add_index :items, :sku
  end
end
