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
	def turbo_stream_toast(message: nil, type: "success")
		if message.present?
			turbo_stream_action_tag :toast, message: message, type: type
		else
			safe_join(flash.map do |flash_type, flash_message|
				turbo_stream_action_tag :toast, message: flash_message, type: flash_type
			end)
		end
	end
end
