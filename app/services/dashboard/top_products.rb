module Dashboard
  class TopProducts
    def initialize(period)
      @period = period
    end

    def call
      Rails.cache.fetch(["dashboard", "top_products", period.cache_key], expires_in: 60.seconds) do
        {
          revenue: products_ordered_by("SUM(sale_items.line_total)"),
          profit: products_ordered_by("SUM(sale_items.profit)")
        }
      end
    end

    private

    attr_reader :period

    def products_ordered_by(metric)
      rows = SaleItem.joins(:sale, product: :item)
                     .merge(Sale.not_cancelled.where(sold_at: period.range))
                     .group("items.id", "items.name", "items.unit_of_measure")
                     .order(Arel.sql("#{metric} DESC"))
                     .limit(10)
                     .pluck(
                       "items.id",
                       "items.name",
                       "items.unit_of_measure",
                       Arel.sql("SUM(sale_items.line_total)"),
                       Arel.sql("SUM(sale_items.profit)"),
                       Arel.sql("SUM(sale_items.quantity)")
                     )
      rows.map do |id, name, unit_of_measure, revenue, profit, quantity|
        {
          id: id,
          name: name,
          unit_of_measure: unit_of_measure,
          revenue: revenue.to_d,
          profit: profit.to_d,
          quantity: quantity.to_d
        }
      end
    end
  end
end
