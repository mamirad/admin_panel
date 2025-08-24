namespace :devices do
  desc "refresh all the linked devices"
  task refresh: :environment do
    Device.device_linked.each do |device|
      RefreshDeviceJob.perform_later(device)
    end
  end
end