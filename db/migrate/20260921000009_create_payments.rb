class CreatePayments < ActiveRecord::Migration[8.1]
  def change
    create_table :payments do |t|
      t.references :sale, null: false, foreign_key: true
      t.string :payment_method, null: false
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.string :reference
      t.references :user, foreign_key: true
      t.timestamps
    end
  end
end
