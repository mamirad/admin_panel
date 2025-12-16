json.extract! customer, :id, :name, :email, :phone, :company_name, :address, :city, :country, :postal_code, :customer_type, :status, :notes, :created_at, :updated_at
json.url customer_url(customer, format: :json)
