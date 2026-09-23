class CreateCouponRedemptions < ActiveRecord::Migration[8.1]
  def change
    create_table :coupon_redemptions do |t|
      t.references :coupon, null: false, foreign_key: true
      t.references :sale, null: false, foreign_key: true
      t.references :business_partner, foreign_key: true, null: true
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.timestamps
    end
  end
end
