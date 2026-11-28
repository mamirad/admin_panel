# frozen_string_literal: true

class DailySalesReport
  ZERO = BigDecimal("0")
  MONEY_PRECISION = 2
  PAYMENT_LABELS = {
    "cash" => "Cash",
    "jazzcash" => "JazzCash",
    "bank" => "Bank",
    "easypaisa" => "Easypaisa",
    "card" => "Card"
  }.freeze

  def sold_items(date)
    lines = sale_items_for(date).map do |sale_item|
      {
        customer: sale_item.sale.business_partner&.name || "Walk-in",
        business_partner_id: sale_item.sale.business_partner_id,
        sold_at: sale_item.sale.sold_at,
        product_name: sale_item.product.item.name,
        quantity: sale_item.quantity.to_d,
        unit_of_measure: sale_item.product.unit_of_measure,
        total_amount: money(sale_item.line_total),
        paid_by: paid_by(sale_item.sale)
      }
    end
    lines.sort_by! { |row| sort_key(row[:product_name], row[:customer]) }
    lines << { customer: "TOTAL", product_name: nil, quantity: nil, total_amount: sum_money(lines, :total_amount), paid_by: nil }
  end

  def product_summary(date)
    lines = sale_items_for(date)
    rows = lines.group_by { |sale_item| sale_item.product.item_id }.map do |_item_id, product_lines|
      {
        product: product_lines.first.product.item.name,
        quantity: product_lines.sum { |sale_item| sale_item.quantity.to_d },
        unit_of_measure: product_lines.first.product.unit_of_measure,
        total: sum_money(product_lines, :line_total)
      }
    end
    rows.sort_by! { |row| sort_key(row[:product]) }
    rows << { product: "TOTAL", quantity: nil, total: sum_money(rows, :total) }
  end

  def credit_sales(date)
    rows = []
    sales_for(date).each do |sale|
      unpaid = money(sale.total.to_d - sale.paid_amount.to_d)
      next unless unpaid.positive?

      sale_items = sale.sale_items.sort_by { |sale_item| sale_item.id }
      total_lines = sale_items.sum { |sale_item| sale_item.line_total.to_d }
      allocated = ZERO

      sale_items.each_with_index do |sale_item, index|
        share = if index == sale_items.length - 1
                  unpaid - allocated
                elsif total_lines.positive?
                  [money(unpaid * sale_item.line_total.to_d / total_lines), unpaid - allocated].min
                else
                  ZERO
                end
        allocated += share
        rows << {
          customer: sale.business_partner&.name || "Walk-in",
          product: sale_item.product.item.name,
          rate: money(sale_item.unit_price),
          quantity: sale_item.quantity.to_d,
          unit_of_measure: sale_item.product.unit_of_measure,
          total: share
        }
      end
    end

    rows.sort_by! { |row| sort_key(row[:product], row[:customer]) }
    rows << { customer: "TOTAL", product: nil, rate: nil, quantity: nil, total: sum_money(rows, :total) }
  end

  def opening_balance(date)
    report_date = normalize_date(date)
    cash_account = Plutus::Account.find_by!(name: "Cash")
    entries = cash_account.entries
                          .where("plutus_entries.date < ?", report_date)
                          .distinct
                          .includes(:debit_amounts, :credit_amounts)
    debit = entries.sum do |entry|
      entry.debit_amounts.select { |amount| amount.account_id == cash_account.id }.sum { |amount| amount.amount.to_d }
    end
    credit = entries.sum do |entry|
      entry.credit_amounts.select { |amount| amount.account_id == cash_account.id }.sum { |amount| amount.amount.to_d }
    end
    normal_credit_balance = cash_account.class.normal_credit_balance ^ cash_account.contra
    money(normal_credit_balance ? credit - debit : debit - credit)
  end

  def summary(date)
    report_date = normalize_date(date)
    sold_total = sold_items(report_date).last.fetch(:total_amount)
    credit_total = credit_sales(report_date).last.fetch(:total)
    opening = opening_balance(report_date)
    total_sale_amount = money(opening + sold_total)
    closing = money(total_sale_amount - credit_total)
    net_collected = money(closing - opening)
    cash_in_shop = money(Plutus::Account.find_by!(name: "Cash in Shop").balance)
    cash_collected = payments_for(report_date)
                     .select { |payment| cash_payment?(payment) }
                     .sum { |payment| payment.amount.to_d }

    {
      opening_balance: opening,
      table1_total: sold_total,
      total_sale_amount: total_sale_amount,
      credit_total: credit_total,
      closing_balance: closing,
      net_collected_sales: net_collected,
      cash_in_shop: cash_in_shop,
      expected_at_day_end: net_collected + cash_in_shop,
      cash_only_collected: money(cash_collected),
      expected_cash_in_drawer: money(cash_collected) + cash_in_shop
    }
  end

  private

  def normalize_date(date)
    return date.to_date if date.respond_to?(:to_date) && !date.is_a?(String)

    Date.iso8601(date.to_s)
  rescue Date::Error
    raise ArgumentError, "Report date must be a valid date"
  end

  def day_range(date)
    local_start = normalize_date(date).in_time_zone.beginning_of_day
    local_start...local_start.tomorrow
  end

  def sales_for(date)
    Sale.not_cancelled
        .where(sold_at: day_range(date))
        .includes(:business_partner, :payments, sale_items: { product: :item })
        .order(:id)
  end

  def sale_items_for(date)
    SaleItem.joins(:sale)
            .merge(Sale.not_cancelled.where(sold_at: day_range(date)))
            .includes(sale: [:business_partner, :payments], product: :item)
            .to_a
  end

  def payments_for(date)
    Payment.joins(:sale)
           .merge(Sale.not_cancelled.where(sold_at: day_range(date)))
           .includes(:account)
  end

  def paid_by(sale)
    labels = sale.payments.sort_by(&:id).filter_map do |payment|
      payment_label(payment)
    end.uniq
    labels.any? ? labels.join(" + ") : "Credit"
  end

  def payment_label(payment)
    account_name = payment.account&.name
    return "Bank" if account_name.to_s.match?(/\Abank\b/i)
    return account_name if account_name.present?

    PAYMENT_LABELS[payment.payment_method]
  end

  def cash_payment?(payment)
    return payment.account.name.casecmp?("Cash") if payment.account.present?

    payment.payment_method == "cash"
  end

  def money(value)
    value.to_d.round(MONEY_PRECISION)
  end

  def sum_money(records, attribute)
    money(records.sum { |record| record.respond_to?(attribute) ? record.public_send(attribute).to_d : record.fetch(attribute).to_d })
  end

  def sort_key(*values)
    values.map { |value| value.to_s.downcase }
  end
end
