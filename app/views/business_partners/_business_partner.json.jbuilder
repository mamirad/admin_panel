json.extract! business_partner, :id, :name, :partner_type, :status, :email, :phone, :mobile, :website, :address_line_1, :address_line_2, :city, :state, :postal_code, :country, :tax_number, :registration_number, :payment_terms, :credit_limit, :notes, :created_at, :updated_at
json.url business_partner_url(business_partner, format: :json)
