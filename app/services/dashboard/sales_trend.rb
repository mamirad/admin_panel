module Dashboard
  class SalesTrend
    def initialize(period)
      @period = period
    end

    def call
      Rails.cache.fetch(["dashboard", "sales_trend", period.cache_key], expires_in: 60.seconds) do
        {
          sales_and_profit: sales_and_profit,
          payment_mix: payment_mix,
          profit_and_expenses: profit_and_expenses
        }
      end
    end

    private

    attr_reader :period

    def sales_and_profit
      sales = Sale.not_cancelled.where(sold_at: period.range)
      expression = bucket_expression("sales.sold_at", period.grouping)
      sales_values = sales.group(Arel.sql(expression)).sum(:total)
      profit_values = SaleItem.joins(:sale)
                              .merge(sales)
                              .group(Arel.sql(expression))
                              .sum(:profit)
      buckets = buckets_for(period.range.begin.to_date, period.range.end.to_date, period.grouping)

      {
        has_data: sales_values.any? || profit_values.any?,
        series: [
          { name: "Sales", data: fill_buckets(buckets, sales_values, period.grouping) },
          { name: "Profit", data: fill_buckets(buckets, profit_values, period.grouping) }
        ]
      }
    end

    def payment_mix
      values = Payment.where(created_at: period.range)
                      .joins(:sale)
                      .merge(Sale.not_cancelled)
                      .group(:payment_method)
                      .sum(:amount)

      { has_data: values.any?, data: values.transform_values(&:to_d) }
    end

    def profit_and_expenses
      today = Time.zone.today
      range = (today.beginning_of_month - 11.months).beginning_of_month.beginning_of_day..today.end_of_month.end_of_day
      expression = bucket_expression("sales.sold_at", :month)
      sales = Sale.not_cancelled.where(sold_at: range)
      profit_values = SaleItem.joins(:sale).merge(sales).group(Arel.sql(expression)).sum(:profit)
      expense_expression = bucket_expression("expenses.date_at", :month)
      expense_values = Expense.where(date_at: range).group(Arel.sql(expense_expression)).sum(:amount)
      buckets = buckets_for(range.begin.to_date, range.end.to_date, :month)

      {
        has_data: profit_values.any? || expense_values.any?,
        series: [
          { name: "Profit", data: fill_buckets(buckets, profit_values, :month) },
          { name: "Expenses", data: fill_buckets(buckets, expense_values, :month) }
        ]
      }
    end

    def bucket_expression(column, grouping)
      adapter = ActiveRecord::Base.connection.adapter_name.downcase
      format = grouping == :day ? "%Y-%m-%d" : "%Y-%m"

      if adapter.include?("sqlite")
        "strftime('#{format}', #{column})"
      else
        unit = grouping == :day ? "day" : "month"
        "date_trunc('#{unit}', #{column})"
      end
    end

    def buckets_for(start_date, end_date, grouping)
      date = grouping == :day ? start_date : start_date.beginning_of_month
      final_date = grouping == :day ? end_date : end_date.beginning_of_month
      buckets = []

      while date <= final_date
        buckets << date
        date = grouping == :day ? date + 1.day : date.next_month
      end

      buckets
    end

    def fill_buckets(buckets, values, grouping)
      normalized = values.each_with_object({}) do |(key, amount), result|
        date_string = key.to_s
        date_string = "#{date_string}-01" if grouping == :month && date_string.match?(/\A\d{4}-\d{2}\z/)
        date = key.is_a?(String) ? Date.parse(date_string) : key.to_date
        date = date.beginning_of_month if grouping == :month
        result[date] = amount.to_d
      end

      buckets.to_h { |date| [date.iso8601, normalized.fetch(date, 0.to_d)] }
    end
  end
end
