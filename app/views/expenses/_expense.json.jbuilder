json.extract! expense, :id, :date_at, :amount, :details, :expense_account_id, :payment_account_id, :created_at, :updated_at
json.url expense_url(expense, format: :json)
