json.extract! inventory, :id, :item_id, :warehouse_id, :transaction_type, :quantity, :unit_purchase_cost, :unit_sale_cost, :transaction_date, :reference_type, :reference_id, :created_at, :updated_at
json.url inventory_url(inventory, format: :json)
