class CreateSales < ActiveRecord::Migration[8.1]
  def change
    create_table :sales do |t|
      t.string :client_uuid, null: false
      t.string :invoice_no, null: false
      t.references :pos_device, foreign_key: true, null: true
      t.integer :business_partner_id
      t.references :user, null: false, foreign_key: true
      t.references :synced_by, foreign_key: { to_table: :users }, null: true
      t.integer :status, null: false, default: 0
      t.decimal :subtotal, precision: 12, scale: 2, null: false, default: 0
      t.decimal :discount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :tax, precision: 12, scale: 2, null: false, default: 0
      t.decimal :total, precision: 12, scale: 2, null: false, default: 0
      t.decimal :paid_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :change_given, precision: 12, scale: 2, null: false, default: 0
      t.boolean :prices_include_tax, null: false, default: false
      t.string :coupon_code
      t.datetime :sold_at, null: false
      t.datetime :synced_at
      t.boolean :created_offline, null: false, default: false
      t.boolean :needs_review, null: false, default: false
      t.text :review_notes
      t.references :reviewed_by, foreign_key: { to_table: :users }, null: true
      t.datetime :reviewed_at
      t.text :note
      t.text :cancel_reason
      t.references :cancelled_by, foreign_key: { to_table: :users }, null: true
      t.datetime :cancelled_at
      t.timestamps
    end

    add_index :sales, :client_uuid, unique: true
    add_index :sales, :invoice_no, unique: true
    add_index :sales, :status
    add_index :sales, :sold_at
    add_index :sales, :needs_review
  end
end
