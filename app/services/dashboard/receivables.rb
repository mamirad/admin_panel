module Dashboard
  class Receivables
    def initialize(period)
      @period = period
    end

    def call
      Rails.cache.fetch(["dashboard", "receivables", period.cache_key], expires_in: 60.seconds) do
        {
          customers: customers,
          over_credit_limit: over_credit_limit,
          suppliers: suppliers
        }
      end
    end

    private

    attr_reader :period

    def customers
      balances = outstanding_sales
        .joins(:business_partner)
        .merge(BusinessPartner.customer)
        .group(:business_partner_id)
        .order(Arel.sql("SUM(sales.total - sales.paid_amount) DESC"))
        .limit(5)
        .pluck(:business_partner_id, Arel.sql("SUM(sales.total - sales.paid_amount)"))
      walk_in_balance = outstanding_sales.where(business_partner_id: nil).sum("sales.total - sales.paid_amount").to_d
      partners = BusinessPartner.where(id: balances.map(&:first)).pluck(:id, :name).to_h
      rows = balances.map do |partner_id, amount|
        { id: partner_id, name: partners.fetch(partner_id), amount: amount.to_d }
      end
      rows << { id: nil, name: "Walk-in / no customer", amount: walk_in_balance } if walk_in_balance.positive?

      rows
    end

    def over_credit_limit
      outstanding_sales
        .joins(:business_partner)
        .merge(BusinessPartner.customer)
        .where("business_partners.credit_limit > 0")
        .group("business_partners.id", "business_partners.name", "business_partners.credit_limit")
        .having("SUM(sales.total - sales.paid_amount) > business_partners.credit_limit")
        .order(Arel.sql("SUM(sales.total - sales.paid_amount) DESC"))
        .limit(5)
        .pluck(
          "business_partners.id",
          "business_partners.name",
          Arel.sql("SUM(sales.total - sales.paid_amount)"),
          "business_partners.credit_limit"
        )
        .map do |id, name, balance, limit|
          { id: id, name: name, balance: balance.to_d, limit: limit.to_d, over: balance.to_d - limit.to_d }
        end
    end

    def suppliers
      balances = PartnerTransaction.joins(:business_partner)
                                   .merge(BusinessPartner.supplier)
                                   .group(:business_partner_id)
                                   .having("SUM(partner_transactions.credit) - SUM(partner_transactions.debit) > 0")
                                   .order(Arel.sql("SUM(partner_transactions.credit) - SUM(partner_transactions.debit) DESC"))
                                   .limit(5)
                                   .sum("partner_transactions.credit - partner_transactions.debit")
      partners = BusinessPartner.where(id: balances.keys).pluck(:id, :name).to_h

      balances.map do |partner_id, amount|
        { id: partner_id, name: partners.fetch(partner_id), amount: amount.to_d }
      end
    end

    def outstanding_sales
      Sale.where(status: %i[unpaid partially_paid])
    end
  end
end
