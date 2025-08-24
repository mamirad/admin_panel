namespace :devices do
  desc "refresh all the linked devices"
  task refresh: :environment do
    Device.device_linked.each(&:recall_session)
  end
end