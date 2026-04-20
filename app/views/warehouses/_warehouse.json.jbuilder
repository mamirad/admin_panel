json.extract! warehouse, :id, :name, :code, :warehouse_type, :status, :created_at, :updated_at
json.url warehouse_url(warehouse, format: :json)
