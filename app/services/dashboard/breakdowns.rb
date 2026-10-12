module Dashboard
  class Breakdowns
    WEEKDAYS = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday].freeze

    def initialize(period)
      @period = period
    end

    def call
      Rails.cache.fetch(["dashboard", "breakdowns", period.cache_key], expires_in: 60.seconds) do
        {
          categories: categories,
          cashiers: cashiers,
          pos_devices: pos_devices
        }
      end
    end

    def busiest_times
      Rails.cache.fetch(["dashboard", "busiest_times", period.cache_key], expires_in: 60.seconds) do
        busiest_times_data
      end
    end

    private

    attr_reader :period

    def categories
      rows = SaleItem.joins(
        "INNER JOIN sales ON sales.id = sale_items.sale_id " \
        "INNER JOIN inventories ON inventories.id = sale_items.product_id " \
        "INNER JOIN items ON items.id = inventories.item_id " \
        "LEFT JOIN categories ON categories.id = items.category_id"
      ).merge(Sale.not_cancelled.where(sold_at: period.range))
       .group(Arel.sql("COALESCE(categories.name, 'Uncategorized')"))
       .pluck(Arel.sql("COALESCE(categories.name, 'Uncategorized')"), Arel.sql("SUM(sale_items.line_total)"))

      { has_data: rows.any?, data: rows.to_h { |name, amount| [name, amount.to_d] } }
    end

    def busiest_times_data
      adapter = ActiveRecord::Base.connection.adapter_name.downcase
      weekday_expression, hour_expression = if adapter.include?("sqlite")
        ["CAST(strftime('%w', sales.sold_at) AS INTEGER)", "CAST(strftime('%H', sales.sold_at) AS INTEGER)"]
      else
        ["CAST(EXTRACT(DOW FROM sales.sold_at) AS INTEGER)", "CAST(EXTRACT(HOUR FROM sales.sold_at) AS INTEGER)"]
      end
      values = Sale.not_cancelled.where(sold_at: period.range)
                   .group(Arel.sql(weekday_expression), Arel.sql(hour_expression))
                   .count
      counts = Array.new(7) { Array.new(24, 0) }
      values.each { |(weekday, hour), count| counts[weekday][hour] = count }

      {
        has_data: values.any?,
        weekdays: WEEKDAYS,
        hours: (0..23).to_a,
        counts: counts,
        max_count: counts.flatten.max || 0
      }
    end

    def cashiers
      values = Sale.not_cancelled.where(sold_at: period.range)
                   .joins(:user)
                   .group("users.email")
                   .count

      { has_data: values.any?, data: values }
    end

    def pos_devices
      values = Sale.not_cancelled.where(sold_at: period.range)
                   .joins(:pos_device)
                   .group("pos_devices.name")
                   .count

      { has_data: values.any?, device_count: PosDevice.count, data: values }
    end
  end
end
