class Contact < ApplicationRecord
  acts_as_tenant(:user)
  has_many :campaign_contacts
  has_many :campaigns, through: :campaign_contacts

  validates :phone, presence: true

end
