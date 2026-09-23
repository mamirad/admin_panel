class Promotion < ApplicationRecord
  PROMO_TYPES = %w[percent_off amount_off buy_x_get_y].freeze
  SCOPES = %w[product category order].freeze

  belongs_to :product, class_name: "Item", optional: true

  validates :name, presence: true
  validates :promo_type, inclusion: { in: PROMO_TYPES }
  validates :scope, inclusion: { in: SCOPES }
  validates :buy_qty, :get_qty, numericality: { greater_than: 0 }, if: -> { promo_type == "buy_x_get_y" }

  scope :running, ->(t = Time.current) {
    where(active: true)
      .where("starts_at IS NULL OR starts_at <= ?", t)
      .where("ends_at IS NULL OR ends_at >= ?", t)
  }

  validate :order_scope_rules

  private

  def order_scope_rules
    return unless scope == "order"

    return if %w[percent_off amount_off].include?(promo_type)

    errors.add(:scope, "order promotions must be percent_off or amount_off")
  end
end
