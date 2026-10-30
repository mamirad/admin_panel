class AddAccountToPayments < ActiveRecord::Migration[8.1]
  def change
    add_reference :payments, :account, foreign_key: { to_table: :plutus_accounts }
  end
end
