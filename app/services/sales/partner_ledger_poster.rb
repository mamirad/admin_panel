module Sales
  class PartnerLedgerPoster
    def self.post_sale(sale)
      new(sale).post_sale
    end

    def self.post_payment(sale, payment, transaction_date: sale.sold_at.to_date)
      return unless sale.business_partner&.customer?

      PartnerTransaction.create!(
        business_partner: sale.business_partner,
        transaction_type: :payment,
        debit: 0,
        credit: payment.amount,
        transaction_date: transaction_date,
        reference: payment,
        note: "Payment received for #{sale.invoice_no}"
      )
    end

    def self.payment_account_id(payment)
      return payment.account_id if payment.account_id.present?

      names = {
        "cash" => "Cash",
        "jazzcash" => "JazzCash",
        "easypaisa" => "Easypaisa",
        "card" => "Card"
      }
      Plutus::Account.find_by!(name: names.fetch(payment.payment_method)).id
    end

    def initialize(sale)
      @sale = sale
    end

    def post_sale
      return unless @sale.business_partner&.customer?

      PartnerTransaction.create!(
        business_partner: @sale.business_partner,
        transaction_type: :sale,
        debit: @sale.total,
        credit: 0,
        transaction_date: @sale.sold_at.to_date,
        reference: @sale,
        note: "Sale #{@sale.invoice_no}"
      )

      @sale.payments.each { |payment| self.class.post_payment(@sale, payment) }
    end
  end
end