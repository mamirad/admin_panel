class Coupon < ApplicationRecord
  belongs_to :business_partner, optional: true
  has_many :coupon_redemptions, dependent: :restrict_with_error

  before_validation { self.code = code.to_s.strip.upcase }

  validates :code, presence: true, uniqueness: true
  validates :discount_type, inclusion: { in: %w[percent amount] }
  validates :value, numericality: { greater_than: 0 }

  def self.generate_code
    alphabet = ("A".."Z").to_a + ("2".."9").to_a - %w[I O]
    loop do
      code = Array.new(8) { alphabet.sample }.join
      return code unless exists?(code: code)
    end
  end

  def check(order_amount:, customer: nil, business_partner: nil, at: Time.current)
    partner = business_partner || customer

    return [false, "Coupon is inactive"] unless active
    return [false, "Coupon not started yet"] if starts_at && starts_at > at
    return [false, "Coupon expired"] if expires_at && expires_at < at
    return [false, "Coupon usage limit reached"] if usage_limit && used_count >= usage_limit
    return [false, "Minimum order is #{min_order_amount}"] if min_order_amount && order_amount < min_order_amount
    return [false, "Coupon is for a specific customer"] if business_partner_id && business_partner_id != partner&.id

    if per_customer_limit
      return [false, "Select a customer to use this coupon"] if partner.nil?
      return [false, "Customer already used this coupon"] if coupon_redemptions.where(business_partner: partner).count >= per_customer_limit
    end

    [true, nil]
  end
end
