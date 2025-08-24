class Device < ApplicationRecord
  enum :status, [ :device_pending, :device_linked, :device_scanned, :device_failed ]
  has_many :wa_messages, dependent: :destroy

  validates :name, presence: true
  acts_as_tenant(:user)

  def new_setup
    QrCodeService.new(device: self).call
  end
  handle_asynchronously :new_setup

  def recall_session
    RefreshDevicesService.new(device: self).call
  end
  handle_asynchronously :recall_session
end
