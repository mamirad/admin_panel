json.extract! item, :id, :name, :sku, :unit_of_measure, :valuation_method, :product_kind, :status, :created_at, :updated_at
json.url item_url(item, format: :json)
