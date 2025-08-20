json.extract! device, :id, :name, :status, :webhook_url, :qr_code, :created_at, :updated_at
json.url device_url(device, format: :json)
