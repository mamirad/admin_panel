json.extract! tax_rate, :id, :name, :code, :rate, :tax_type, :detail, :status, :created_at, :updated_at
json.url tax_rate_url(tax_rate, format: :json)
