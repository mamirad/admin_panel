class CreateExpenses < ActiveRecord::Migration[8.1]
  def change
    create_table :expenses do |t|
      t.datetime :date_at
      t.decimal :amount, precision: 12, scale: 2
      t.text :details
      t.references :expense_account, type: :integer, foreign_key: { to_table: :plutus_accounts }
      t.references :payment_account, type: :integer, foreign_key: { to_table: :plutus_accounts }
      t.index :date_at
      t.timestamps
    end
  end
end
