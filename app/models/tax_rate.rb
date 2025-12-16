class TaxRate < ApplicationRecord
	enum :status, [:active, :disable]
	enum :tax_type, [:sales, :purchase]
end

