class AddCategoriesImagesAndSaleProfit < ActiveRecord::Migration[8.1]
  def up
    create_table :categories do |t|
      t.string :name, null: false
      t.text :description
      t.timestamps
    end
    add_index :categories, :name, unique: true

    add_column :items, :unit_sale_cost, :decimal, precision: 12, scale: 2
    add_reference :items, :category, foreign_key: true

    add_column :sale_items, :profit, :decimal, precision: 12, scale: 2, default: 0, null: false
    add_column :sale_items, :unit_purchase_cost, :decimal, precision: 12, scale: 2
    add_column :sale_items, :unit_sale_cost, :decimal, precision: 12, scale: 2

    if foreign_key_exists?(:sale_items, :items, column: :product_id)
      remove_foreign_key :sale_items, :items, column: :product_id
    end
    unless foreign_key_exists?(:sale_items, :inventories, column: :product_id)
      add_foreign_key :sale_items, :inventories, column: :product_id
    end
  end

  def down
    remove_column :sale_items, :unit_sale_cost
    remove_column :sale_items, :unit_purchase_cost
    remove_column :sale_items, :profit
    remove_reference :items, :category, foreign_key: true
    remove_column :items, :unit_sale_cost
    remove_index :categories, :name
    drop_table :categories
  end
end
