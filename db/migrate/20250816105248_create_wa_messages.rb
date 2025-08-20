class CreateWaMessages < ActiveRecord::Migration[8.0]
  def change
    create_table :wa_messages do |t|
      t.text :msg
      t.integer :status, default: 0, null: false
      t.string :wa_number
      t.string :error
      t.references :device, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
  end
end
