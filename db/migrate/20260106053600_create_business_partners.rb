class CreateBusinessPartners < ActiveRecord::Migration[8.1]
  def change
    create_table :business_partners do |t|
      t.string :name
      t.integer :partner_type, default: 0
      t.integer :status, default: 0
      t.string :email
      t.string :phone
      t.string :mobile
      t.string :website
      t.string :address_line_1
      t.string :address_line_2
      t.string :city
      t.string :state
      t.string :postal_code
      t.string :country
      t.string :tax_number
      t.string :registration_number
      t.integer :payment_terms, default: 0
      t.decimal :credit_limit
      t.text :notes

      t.timestamps
    end
  end
end
