class Accounts::LedgerService
  def initialize(account)
    @account = account
  end

  def call
    running_balance = BigDecimal("0")

    entries.map do |entry|
      debit = amount_for(entry.debit_amounts)
      credit = amount_for(entry.credit_amounts)
      running_balance += normal_credit_balance? ? credit - debit : debit - credit

      {
        date: entry.date,
        business_partner: business_partner_for(entry.commercial_document),
        products: products_for(entry.commercial_document),
        description: entry.description,
        debit: debit,
        credit: credit,
        balance: running_balance
      }
    end
  end

  private

  attr_reader :account

  def entries
    @entries ||= account.entries
                        .distinct
                        .includes(:debit_amounts, :credit_amounts)
                        .order(:date, :id)
  end

  def amount_for(amounts)
    amounts.select { |amount| amount.account_id == account.id }
           .sum { |amount| amount.amount.to_d }
  end

  def normal_credit_balance?
    account.class.normal_credit_balance ^ account.contra
  end

  def products_for(document)
    case document
    when Inventory
      [document.item]
    when ProductionRun
      document.production_run_inputs.includes(inventory: :item).map { |input| input.inventory.item }.uniq
    when Sale
      document.sale_items.includes(product: :item).map { |sale_item| sale_item.product.item }.uniq
    else
      []
    end
  end

  def business_partner_for(document)
    document.business_partner if document.respond_to?(:business_partner)
  end
end