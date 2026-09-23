class CreatePromotions < ActiveRecord::Migration[8.1]
  def change
    create_table :promotions do |t|
      t.string :name, null: false
      t.string :promo_type, null: false
      t.string :scope, null: false
      t.references :product, foreign_key: { to_table: :items }, null: true
      t.bigint :category_id
      t.decimal :value, precision: 12, scale: 2
      t.integer :buy_qty
      t.integer :get_qty
      t.decimal :min_order_amount, precision: 12, scale: 2
      t.datetime :starts_at
      t.datetime :ends_at
      t.integer :priority, null: false, default: 0
      t.boolean :stackable, null: false, default: false
      t.boolean :active, null: false, default: true
      t.timestamps
    end
  end
end
