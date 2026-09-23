class CreateCoupons < ActiveRecord::Migration[8.1]
  def change
    create_table :coupons do |t|
      t.string :code, null: false
      t.string :discount_type, null: false
      t.decimal :value, precision: 12, scale: 2, null: false
      t.decimal :min_order_amount, precision: 12, scale: 2
      t.decimal :max_discount_amount, precision: 12, scale: 2
      t.datetime :starts_at
      t.datetime :expires_at
      t.integer :usage_limit
      t.integer :per_customer_limit
      t.integer :used_count, null: false, default: 0
      t.references :business_partner, foreign_key: true, null: true
      t.boolean :active, null: false, default: true
      t.timestamps
    end

    add_index :coupons, :code, unique: true
  end
end
