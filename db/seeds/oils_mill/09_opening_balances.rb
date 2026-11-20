require "csv"
require "bigdecimal"

opening_balance_note = "Opening balance set by oils_mill seed"
accounts_receivable = Plutus::Account.find_by!(name: "Accounts Receivable")
opening_balance_equity = Plutus::Account.find_by!(name: "Opening Balance Equity")
customers_csv = Rails.root.join("db/seeds/oils_mill/customers.csv")

CSV.foreach(customers_csv).with_index(1) do |row, line_number|
  next if row.all?(&:blank?)

  unless row.length == 2 && row[0].present? && row[1].present?
    raise ArgumentError, "Expected customer name and balance in #{customers_csv}:#{line_number}"
  end

  customer_name = row[0].strip
  balance = BigDecimal(row[1].strip)
  customer = BusinessPartner.find_or_initialize_by(name: customer_name)
  customer.assign_attributes(partner_type: :customer, status: :active)
  customer.save!

  customer_transaction = PartnerTransaction.find_or_initialize_by(
    business_partner: customer,
    transaction_type: :opening_balance,
    note: opening_balance_note
  )
  customer_transaction.assign_attributes(
    debit: balance.positive? ? balance : 0,
    credit: balance.negative? ? balance.abs : 0,
    transaction_date: Date.current
  )
  customer_transaction.save! unless balance.zero?

  next if balance.zero? || Plutus::Entry.exists?(commercial_document: customer_transaction)

  amount = balance.abs
  debits, credits = if balance.positive?
                      [
                        [{ account: accounts_receivable, amount: amount }],
                        [{ account: opening_balance_equity, amount: amount }]
                      ]
                    else
                      [
                        [{ account: opening_balance_equity, amount: amount }],
                        [{ account: accounts_receivable, amount: amount }]
                      ]
                    end

  Plutus::Entry.create!(
    description: "Opening balance for #{customer.name}",
    date: Date.current,
    commercial_document: customer_transaction,
    debits: debits,
    credits: credits
  )
end
