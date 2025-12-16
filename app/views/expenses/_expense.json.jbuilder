json.extract! expense, :id, :date_at, :amount, :details, :created_at, :updated_at
json.url expense_url(expense, format: :json)
