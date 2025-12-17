class Customer < ApplicationRecord
	include HasPlutusEntry
	enum :status, [:active, :inactive]
	enum :customer_type, [:individual, :corporation]


	after_create :persist_plutus_account

	def persist_plutus_account
		Plutus::Asset.create!(
			name: "#{id}-#{name}"
		)
	end
end
