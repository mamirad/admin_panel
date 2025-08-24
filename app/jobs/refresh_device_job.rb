# app/jobs/refresh_device_job.rb
class RefreshDeviceJob < ApplicationJob
  queue_as :default

  def perform(device)
    RefreshDevicesService.new(device: device).call
  end
end