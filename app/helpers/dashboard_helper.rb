module DashboardHelper
  def money(amount)
    number_to_currency(amount.to_d, unit: "PKR ", precision: 2)
  end

  def delta_badge(current, previous)
    previous = previous.to_d
    return tag.span("-", class: "text-muted") if previous.zero?

    change = ((current.to_d - previous) / previous.abs) * 100
    direction = change.negative? ? "▼" : "▲"
    color = change.negative? ? "text-danger" : "text-success"

    tag.span("#{direction} #{number_to_percentage(change.abs, precision: 1)}", class: color)
  end

  def pct(part, whole)
    whole = whole.to_d
    return 0.to_d if whole.zero?

    part.to_d / whole * 100
  end

  def dashboard_heat_level(count, maximum)
    return 0 if count.zero? || maximum.zero?

    [(count.to_d / maximum * 4).ceil, 4].min
  end
end
