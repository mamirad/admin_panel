module Dashboard
  class Discounts
    def initialize(period)
      @period = period
    end

    def call
      Rails.cache.fetch(["dashboard", "discounts", period.cache_key], expires_in: 60.seconds) do
        sales = Sale.not_cancelled.where(sold_at: period.range)
        discount_total = sales.sum(:discount).to_d
        subtotal = sales.sum(:subtotal).to_d
        redemptions = CouponRedemption.joins(:sale).merge(sales)
        expiry_range = Time.zone.now..(Time.zone.now + 14.days)

        {
          total: discount_total,
          percentage: subtotal.zero? ? 0.to_d : discount_total / subtotal * 100,
          by_kind: SaleDiscount.joins(:sale).merge(sales).group(:kind).sum(:amount).transform_values(&:to_d),
          redemptions_count: redemptions.count,
          redemptions_total: redemptions.sum(:amount).to_d,
          expiring_coupons: Coupon.where(active: true, expires_at: expiry_range)
                                 .order(:expires_at, :id)
                                 .limit(5)
                                 .pluck(:id, :code, :expires_at)
                                 .map { |id, code, expires_at| { id: id, code: code, expires_at: expires_at } }
        }
      end
    end

    private

    attr_reader :period
  end
end
