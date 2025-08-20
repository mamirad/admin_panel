json.extract! wa_message, :id, :msg, :status, :device_id, :created_at, :updated_at
json.url wa_message_url(wa_message, format: :json)
