class CampaignSmsService < BaseService
  def initialize(campaign:, device:nil)
    @campaign = campaign
    @device = device
  end

  def call
    campaign.contacts.each do |contact|
      message = WaMessage.create!(
        campaign: campaign,
        wa_number: contact.phone,
        msg: campaign.msg,
        device_id: select_device
      )
      message.process_sms
    end
  rescue Exception => e
    debugger
    puts e.message
  end

  private
  attr_reader :device, :campaign

  def select_device
    (device && device.id) || Device.device_linked.ids.sample
  end
end
