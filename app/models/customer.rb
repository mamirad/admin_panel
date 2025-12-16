class Customer < ApplicationRecord
	enum :status, [:active, :inactive]
	enum :customer_type, [:individual, :corporation]
end
