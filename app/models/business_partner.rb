class BusinessPartner < ApplicationRecord
  enum :partner_type, [:customer, :buyer, :other]
  enum :status, [:active, :disabled]
end
