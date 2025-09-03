module ApplicationHelper
	def current_menu(name)
		case name
		when 'campaigns'
			'campaigns_menu'
		when 'contacts'
			'contacts_menu'
		when 'devices'
			'devices_menu'
		end
	end
end
