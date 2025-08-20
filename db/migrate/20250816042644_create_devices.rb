class CreateDevices < ActiveRecord::Migration[8.0]
  def change
    create_table :devices do |t|
      t.string :name
      t.integer :status, default: 0, null: false
      t.string :webhook_url
      t.text :qr_code
      t.string :error
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
  end
end
