module AccountsHelper
	def friendly_account_name(name)
		case name
		when 'Plutus::Asset'
			'Asset'
		when 'Plutus::Equity'
			'Equity'
		when 'Plutus::Expense'
			'Expense'
		when 'Plutus::Liability'
			'Liability'
		when 'Plutus::Revenue'
			'Revenue'
		end
	end
end
