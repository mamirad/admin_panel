class CreateExpenses < ActiveRecord::Migration[8.1]
  def change
    create_table :expenses do |t|
      t.datetime :date_at
      t.float :amount
      t.text :details

      t.timestamps
    end
  end
end
