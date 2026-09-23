class CouponRedemption < ApplicationRecord
  belongs_to :coupon
  belongs_to :sale
  belongs_to :business_partner, optional: true
end
