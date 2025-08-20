class WaMessage < ApplicationRecord
  belongs_to :device
  acts_as_tenant(:user)
  enum :status, [ :pending, :sent, :failed ]
  validates :msg,:wa_number, presence: true

  def process_sms
    SendSmsService.new(message: self, device: device).call
  end
  handle_asynchronously :process_sms, priority: 1
end
