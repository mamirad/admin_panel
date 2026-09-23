class CreatePosDevices < ActiveRecord::Migration[8.1]
  def change
    create_table :pos_devices do |t|
      t.string :code, null: false
      t.string :name
      t.datetime :last_seen_at
      t.datetime :last_sync_at
      t.integer :last_invoice_seq, null: false, default: 0
      t.integer :pending_count, null: false, default: 0
      t.timestamps
    end

    add_index :pos_devices, :code, unique: true
  end
end
