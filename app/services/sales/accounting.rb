module Sales
  class Accounting
    def self.post_sale(sale)
      new(sale).post_sale
    end

    def self.post_payment(sale, payment, transaction_date: Date.current)
      amount_account = payment.account || account_for_payment(payment.payment_method)
      receivable = Plutus::Account.find_or_create_by!(name: "Accounts Receivable")
      Plutus::Entry.create!(description: "Payment for #{sale.invoice_no}", date: transaction_date, commercial_document: sale,
                            debits: [{ account: amount_account, amount: payment.amount }],
                            credits: [{ account: receivable, amount: payment.amount }])
    end

    def self.account_for_payment(method)
      names = {
        "cash" => "Cash",
        "jazzcash" => "JazzCash",
        "easypaisa" => "Easypaisa",
        "card" => "Card"
      }
      Plutus::Account.find_or_create_by!(name: names.fetch(method.to_s), type: "Plutus::Asset")
    end

    def initialize(sale)
      @sale = sale
    end

    def post_sale
      account_receiveable = Plutus::Account.find_or_create_by!(name: "Accounts Receivable", type: "Plutus::Asset")
      account_sale_discounts = Plutus::Account.find_or_create_by!(name: "Sales Discounts", type: "Plutus::Revenue")
      account_sale_revenue = Plutus::Account.find_or_create_by!(name: "Sales Revenue", type: "Plutus::Revenue")
      account_profit_on_sales = Plutus::Account.find_or_create_by!(name: "Profit on Sales", type: "Plutus::Revenue")
      account_sale_tax_payable = Plutus::Account.find_or_create_by!(name: "Sales Tax Payable", type: "Plutus::Liability")
      account_cogs = Plutus::Account.find_or_create_by!(name: "Cost of Goods Sold", type: "Plutus::Expense")
      account_inventory = Plutus::Account.find_or_create_by!(name: "Inventory", type: "Plutus::Asset")

      debits = @sale.payments.map { |payment| { account: self.class.account_for_payment(payment.payment_method), amount: payment.amount } }
      if @sale.balance_due.positive?
        debits << { account: account_receiveable, amount: @sale.balance_due }
      end
      if @sale.discount.positive?
        debits << { account: account_sale_discounts, amount: @sale.discount }
      end

      profit = @sale.sale_items.sum { |item| item.profit.to_d }.round(2)
      gross_revenue = @sale.total + @sale.discount - @sale.tax
      # Split the existing revenue credit into the recorded margin and its remainder; losses debit the same account.
      debits << { account: account_profit_on_sales, amount: profit.abs } if profit.negative?
      sales_revenue = gross_revenue - profit
      credits = [{ account: account_sale_revenue, amount: sales_revenue }]
      credits << { account: account_profit_on_sales, amount: profit } if profit.positive?
      credits << { account: account_sale_tax_payable, amount: @sale.tax } if @sale.tax.positive?
      Plutus::Entry.create!(description: "Sale #{@sale.invoice_no}", commercial_document: @sale,
                            debits: debits, credits: credits)

      cost = @sale.sale_items.sum { |item| item.unit_purchase_cost.to_d * item.quantity.to_d }
      return unless cost.positive?

      Plutus::Entry.create!(description: "COGS #{@sale.invoice_no}", commercial_document: @sale,
                            debits: [{ account: account_cogs, amount: cost }],
                            credits: [{ account: account_inventory, amount: cost }])

    end
  end
end