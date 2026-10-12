module Dashboard
  class Kpis
    def initialize(period)
      @period = period
    end

    def call
      Rails.cache.fetch(["dashboard", "kpis", period.cache_key], expires_in: 60.seconds) do
        current = period_values(period.range)
        previous = period_values(period.previous_range)

        {
          sales: period_kpi("Sales", current[:sales], previous[:sales]),
          orders: period_kpi(
            "Orders",
            current[:orders],
            previous[:orders],
            subtext: { label: "Average basket", type: :money, value: average_basket(current) }
          ),
          gross_profit: period_kpi(
            "Gross profit",
            current[:gross_profit],
            previous[:gross_profit],
            subtext: { label: "Margin", type: :percentage, value: percentage(current[:gross_profit], current[:sales]) }
          ),
          expenses: period_kpi("Expenses", current[:expenses], previous[:expenses]),
          net_profit: period_kpi("Net profit", current[:net_profit], previous[:net_profit]),
          cash_collected: period_kpi("Cash collected", current[:cash_collected], previous[:cash_collected]),
          receivable: as_of_kpi("Receivable", receivable),
          payable: as_of_kpi("Owed to suppliers", payable),
          stock_value: as_of_kpi("Stock value", stock_value)
        }
      end
    end

    private

    attr_reader :period

    def period_values(range)
      sales = Sale.not_cancelled.where(sold_at: range)
      gross_profit = SaleItem.joins(:sale).merge(sales).sum(:profit).to_d
      expenses = Expense.where(date_at: range).sum(:amount).to_d

      {
        sales: sales.sum(:total).to_d,
        orders: sales.count,
        gross_profit: gross_profit,
        expenses: expenses,
        net_profit: gross_profit - expenses,
        cash_collected: Payment.where(created_at: range).joins(:sale).merge(Sale.not_cancelled).sum(:amount).to_d
      }
    end

    def receivable
      Sale.where(status: %i[unpaid partially_paid]).sum("total - paid_amount").to_d
    end

    def payable
      PartnerTransaction.joins(:business_partner)
                        .merge(BusinessPartner.supplier)
                        .sum("partner_transactions.credit - partner_transactions.debit")
                        .to_d
    end

    def stock_value
      Inventory.where("remaining_quantity > 0")
               .sum("remaining_quantity * unit_purchase_cost")
               .to_d
    end

    def period_kpi(title, current, previous, subtext: nil)
      { title: title, value: current, previous: previous, subtext: subtext, period_based: true }
    end

    def as_of_kpi(title, value)
      { title: title, value: value, previous: nil, subtext: "As of today", period_based: false }
    end

    def average_basket(values)
      values[:orders].zero? ? 0.to_d : values[:sales] / values[:orders]
    end

    def percentage(part, whole)
      whole.zero? ? 0.to_d : part / whole * 100
    end
  end
end
