# frozen_string_literal: true

class Accounts::SetCashInShopBalance
  def initialize(value)
    @value = value
  end

  def call
    target_balance = parse_balance
    account = Plutus::Asset.find_or_create_by!(name: "Cash in Shop")
    cash = Plutus::Asset.find_by!(name: "Cash")

    Plutus::Entry.transaction do
      account.lock!
      difference = (target_balance - account.balance.to_d).round(2)
      next account if difference.zero?

      cash_amount = { account: account, amount: difference.abs }
      cash_source_amount = { account: cash, amount: difference.abs }
      Plutus::Entry.create!(
        description: "Cash in Shop balance transfer",
        date: Date.current,
        debits: difference.positive? ? [cash_amount] : [cash_source_amount],
        credits: difference.positive? ? [cash_source_amount] : [cash_amount]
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
