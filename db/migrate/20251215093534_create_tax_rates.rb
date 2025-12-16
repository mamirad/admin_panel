class CreateTaxRates < ActiveRecord::Migration[8.1]
  def change
    create_table :tax_rates do |t|
      t.string :name
      t.string :code
      t.float :rate
      t.integer :tax_type, default: 0
      t.text :detail
      t.integer :status, default: 0

      t.timestamps
    end
  end
end
