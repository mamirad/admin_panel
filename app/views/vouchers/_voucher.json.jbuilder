json.extract! voucher, :id, :voucher_code, :date_at, :voucher_type, :detail, :amount, :status, :voucherable_id, :voucherable_type, :created_at, :updated_at
json.url voucher_url(voucher, format: :json)
