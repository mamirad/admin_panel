module DevicesHelper
  def status_color(status)
    case status
    when 'device_linked'
        'bg-success'
    when 'device_pending'
        'bg-warning'
    when 'device_failed'
        'bg-danger'
    end
  end
end
