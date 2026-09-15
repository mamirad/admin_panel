class CreatePartnerTransactions < ActiveRecord::Migration[8.1]
  def change
    create_table :partner_transactions do |t|
      t.references :business_partner, null: false, foreign_key: true
      t.string :transaction_type, null: false
      t.decimal :debit, precision: 15, scale: 2, null: false, default: 0
      t.decimal :credit, precision: 15, scale: 2, null: false, default: 0
      t.date :transaction_date, null: false
      t.references :account, foreign_key: { to_table: :plutus_accounts }
      t.string :reference_type
      t.bigint :reference_id
      t.text :note
      t.timestamps
    end

    add_index :partner_transactions, [:reference_type, :reference_id]
    add_index :partner_transactions, [:business_partner_id, :transaction_date]
  end
end