json.extract! product, :id, :name, :sku, :detail, :category, :unit_of_measure, :cost_price, :sale_price, :qty_on_hand, :status, :tax_rate, :created_at, :updated_at
json.url product_url(product, format: :json)
