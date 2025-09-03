class CampaignContact < ApplicationRecord
  belongs_to :campaign
  belongs_to :contact
  acts_as_tenant(:user)
end
