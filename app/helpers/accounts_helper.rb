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

	def accounts_list(form, field, kind=nil, scope=Plutus::Account.all, klasses=nil)
		scope = scope.where(type: kind) if kind.present?
		form.select field.to_sym, options_for_select(scope.map { |acc| ["#{acc.name}(Bal: #{acc.balance})", acc.id] }), {}, class: "form-control select2 #{klasses}"
	end
end
