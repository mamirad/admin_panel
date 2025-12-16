class CreateVouchers < ActiveRecord::Migration[8.1]
  def change
    create_table :vouchers do |t|
      t.string :voucher_code
      t.date :date_at
      t.integer :voucher_type
      t.text :detail
      t.float :amount
      t.integer :status
      t.references :voucherable, polymorphic: true, null: false

      t.timestamps
    end
  end
end
