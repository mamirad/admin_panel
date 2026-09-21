json.extract! inventory, :id, :item_id, :warehouse_id, :transaction_type, :quantity, :unit_purchase_cost, :unit_sale_cost, :description, :unit_of_measure, :status, :barcode, :batch_number, :expiry_date, :reorder_level, :reorder_quantity, :reserved_quantity, :transaction_date, :reference_type, :reference_id, :created_at, :updated_at
json.url inventory_url(inventory, format: :json)
