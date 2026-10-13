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
      runs = ProductionRun.includes(
        { production_run_inputs: { inventory: :item } },
        :production_run_outputs
      ).order(production_date: :desc, id: :desc).limit(limit)
      input_item_ids = runs.flat_map { |run| run.production_run_inputs.map { |input| input.inventory.item_id } }.uniq
      expected_ratios = ProductionYieldRule.where(input_item_id: input_item_ids)
                                           .where.not(output_category: :waste)
                                           .group(:input_item_id)
                                           .sum(:expected_ratio)

      runs.map do |run|
        inputs = run.production_run_inputs
        consumed = inputs.sum { |input| input.quantity_consumed.to_d }
        produced = run.production_run_outputs.sum { |output| output.quantity_produced.to_d }
        expected_quantity = inputs.sum do |input|
          ratio = expected_ratios.fetch(input.inventory.item_id, 0.to_d).to_d
          input.quantity_consumed.to_d * ratio
        end
        expected = consumed.zero? ? 0.to_d : expected_quantity / consumed * 100
        actual = consumed.zero? ? 0.to_d : produced / consumed * 100

        {
          id: run.id,
          date: run.production_date,
          reference: run.reference_no.presence || "Run ##{run.id}",
          item_id: inputs.first&.inventory&.item_id,
          item_name: inputs.map { |input| input.inventory.item.name }.uniq.join(", "),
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
      consumed = ProductionRunInput.joins(:production_run)
                                   .merge(runs)
                                   .sum(:quantity_consumed)
                                   .to_d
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
