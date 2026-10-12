class Sale < ApplicationRecord
  include HasPlutusEntry

  belongs_to :business_partner, optional: true
  belongs_to :user
  belongs_to :pos_device, optional: true
  belongs_to :synced_by, class_name: "User", optional: true
  belongs_to :cancelled_by, class_name: "User", optional: true
  belongs_to :reviewed_by, class_name: "User", optional: true

  has_many :sale_items, dependent: :restrict_with_error
  has_many :sale_discounts, dependent: :restrict_with_error
  has_many :payments, dependent: :restrict_with_error
  has_one :coupon_redemption, dependent: :restrict_with_error

  enum :status, { unpaid: 0, partially_paid: 1, paid: 2, cancelled: 3 }

  validates :client_uuid, :invoice_no, :sold_at, presence: true
  validates :business_partner, presence: true, if: -> { (unpaid? || partially_paid?) && !needs_review? }

  scope :needing_review, -> { where(needs_review: true, reviewed_at: nil) }
  scope :not_cancelled, -> { where.not(status: :cancelled) }

  def balance_due
    total - paid_amount
  end

  def total_profit
    sale_items.sum { |sale_item| sale_item.profit.to_d }.round(2)
  end
end
