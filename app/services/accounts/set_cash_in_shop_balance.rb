# frozen_string_literal: true

class Accounts::SetCashInShopBalance
  def initialize(value)
    @value = value
  end

  def call
    target_balance = parse_balance
    account = Plutus::Asset.find_or_create_by!(name: "Cash in Shop")
    equity = Plutus::Equity.find_or_create_by!(name: "Opening Balance Equity")

    Plutus::Entry.transaction do
      account.lock!
      difference = (target_balance - account.balance.to_d).round(2)
      next account if difference.zero?

      cash_amount = { account: account, amount: difference.abs }
      equity_amount = { account: equity, amount: difference.abs }
      Plutus::Entry.create!(
        description: "Cash in Shop balance adjustment",
        date: Date.current,
        debits: difference.positive? ? [cash_amount] : [equity_amount],
        credits: difference.positive? ? [equity_amount] : [cash_amount]
      )
      account
    end
  end

  private

  def parse_balance
    balance = BigDecimal(@value.to_s, exception: false)
    raise ArgumentError, "Enter a valid balance with up to two decimal places." if balance.nil? || !balance.finite? || balance != balance.round(2)
    raise ArgumentError, "Balance cannot be negative." if balance.negative?

    balance
  end
end
