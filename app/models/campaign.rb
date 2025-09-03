class Campaign < ApplicationRecord
  acts_as_tenant(:user)
  validates :name, presence: true
  has_many :campaign_contacts
  has_many :contacts, through: :campaign_contacts
  has_many_attached :medias
  has_many :wa_messages, dependent: :destroy

  accepts_nested_attributes_for :contacts, allow_destroy: true, reject_if: proc { |attributes| attributes['phone'].blank? }
end
