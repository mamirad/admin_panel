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

	def nav_link_to(path, label, icon, active: false, **options)
		content_tag :li do
			link_to path, class: "app-header__link#{' is-active' if active}", aria: (active ? { current: "page" } : {}), **options do
				content_tag(:svg, viewBox: "0 0 24 24", aria: { hidden: true }) do
					content_tag(:path, nil, d: icon)
				end +
				content_tag(:span, label)
			end
		end
	end
	def date_time_format(date_time)
		date_time.strftime("%d %b %Y %I:%M %p")
	end
end
