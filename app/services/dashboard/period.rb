module Dashboard
  class Period
    RANGES = %w[today 7d 30d this_month last_month this_year custom].freeze

    attr_reader :range

    def initialize(params = {})
      @params = params
      @range_name = value_for(:range).presence&.to_s || "this_month"
      raise ArgumentError, "Unsupported dashboard range: #{@range_name}" unless RANGES.include?(@range_name)

      @start_date, @end_date = dates_for(@range_name)
      raise ArgumentError, "Dashboard range end date must not precede its start date" if @end_date < @start_date

      @range = @start_date.beginning_of_day..@end_date.end_of_day
    end

    def previous_range
      days = (@end_date - @start_date).to_i + 1
      previous_end = @start_date.beginning_of_day - 1.second

      (previous_end - (days - 1).days).beginning_of_day..previous_end
    end

    def label
      case @range_name
      when "today" then "Today"
      when "7d" then "Last 7 days"
      when "30d" then "Last 30 days"
      when "this_month" then "This month"
      when "last_month" then "Last month"
      when "this_year" then "This year"
      when "custom" then "#{@start_date.strftime('%b %-d, %Y')} – #{@end_date.strftime('%b %-d, %Y')}"
      end
    end

    def cache_key
      "#{@range_name}:#{@start_date.iso8601}:#{@end_date.iso8601}"
    end

    def grouping
      (@end_date - @start_date).to_i + 1 <= 62 ? :day : :month
    end

    private

    def value_for(key)
      @params[key] || @params[key.to_s]
    end

    def dates_for(range_name)
      today = Time.zone.today

      case range_name
      when "today"
        [today, today]
      when "7d"
        [today - 6.days, today]
      when "30d"
        [today - 29.days, today]
      when "this_month"
        [today.beginning_of_month, today]
      when "last_month"
        month = today.last_month
        [month.beginning_of_month, month.end_of_month]
      when "this_year"
        [today.beginning_of_year, today]
      when "custom"
        [parse_date(value_for(:from), :from), parse_date(value_for(:to), :to)]
      end
    end

    def parse_date(value, name)
      unless value.to_s.match?(/\A\d{4}-\d{2}-\d{2}\z/)
        raise ArgumentError, "Custom dashboard range requires a valid #{name} date in YYYY-MM-DD format"
      end

      Date.iso8601(value)
    rescue Date::Error
      raise ArgumentError, "Custom dashboard range requires a valid #{name} date in YYYY-MM-DD format"
    end
  end
end
