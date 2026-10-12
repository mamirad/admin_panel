module Dashboard
  class Production
    def initialize(period)
      @period = period
    end

    def call
      Rails.cache.fetch(["dashboard", "production", period.cache_key], expires_in: 60.seconds) do
        {
          has_runs: ProductionRun.exists?,
          runs: run_rows(10),
          yield_trend: yield_trend,
          average_yield: average_yield,
          allocated_cost: allocated_cost
        }
      end
    end

    def has_runs?
      Rails.cache.fetch(["dashboard", "production_exists", period.cache_key], expires_in: 60.seconds) do
        ProductionRun.exists?
      end
    end

    private

    attr_reader :period

    def run_rows(limit)
      rows = ProductionRun.joins(
        "INNER JOIN inventories ON inventories.id = production_runs.inventory_id " \
        "INNER JOIN items ON items.id = inventories.item_id " \
        "LEFT JOIN production_run_outputs ON production_run_outputs.production_run_id = production_runs.id"
      ).group(
        "production_runs.id",
        "production_runs.production_date",
        "production_runs.reference_no",
        "production_runs.quantity_consumed",
        "items.id",
        "items.name"
      ).order(production_date: :desc, id: :desc)
       .limit(limit)
       .pluck(
         "production_runs.id",
         "production_runs.production_date",
         "production_runs.reference_no",
         "items.id",
         "items.name",
         "production_runs.quantity_consumed",
         Arel.sql("COALESCE(SUM(production_run_outputs.quantity_produced), 0)")
       )

      expected_ratios = ProductionYieldRule.where(input_item_id: rows.map { |row| row[3] }.uniq)
                                           .group(:input_item_id)
                                           .sum(:expected_ratio)

      rows.map do |id, date, reference, item_id, item_name, consumed, produced|
        consumed = consumed.to_d
        produced = produced.to_d
        expected = expected_ratios.fetch(item_id, 0.to_d).to_d * 100
        actual = consumed.zero? ? 0.to_d : produced / consumed * 100

        {
          id: id,
          date: date,
          reference: reference.presence || "Run ##{id}",
          item_id: item_id,
          item_name: item_name,
          consumed: consumed,
          produced: produced,
          actual_yield: actual,
          expected_yield: expected,
          difference: actual - expected
        }
      end
    end

    def yield_trend
      rows = run_rows(30).reverse
      {
        has_data: rows.any?,
        data: rows.to_h { |row| ["#{row[:date]} #{row[:reference]}", row[:actual_yield]] }
      }
    end

    def average_yield
      runs = ProductionRun.where(production_date: date_range)
      totals = ProductionRunOutput.joins(:production_run)
                                  .merge(runs)
                                  .sum(:quantity_produced)
      consumed = runs.sum(:quantity_consumed).to_d
      produced = totals.to_d

      { has_data: runs.exists?, value: consumed.zero? ? 0.to_d : produced / consumed * 100 }
    end

    def allocated_cost
      ProductionRunOutput.joins(:production_run)
                         .where(production_runs: { production_date: date_range })
                         .sum(:allocated_cost)
                         .to_d
    end

    def date_range
      period.range.begin.to_date..period.range.end.to_date
    end
  end
end
