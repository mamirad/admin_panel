module Sales
  class AddPayment
    class Error < StandardError; end

    def initialize(sale:, user:, payment:)
      @sale = sale
      @user = user
      @payment = payment
    end

    def call
      raise Error, "Sale is already cancelled" if @sale.cancelled?
      raise Error, "Sale is already fully paid" if @sale.balance_due <= 0

      amount = @payment[:amount].to_d
      raise Error, "Payment amount must be greater than zero" unless amount.positive?

      ActiveRecord::Base.transaction do
        sale = Sale.lock.find(@sale.id)
        due = sale.balance_due.to_d
        applied = [amount, due].min
        change = amount - applied

        raise Error, "Change can only be given from cash" if change.positive? && @payment[:payment_method].to_s != "cash"

        payment = Payment.create!(sale: sale, user: @user,
                                  payment_method: @payment[:payment_method],
                                  amount: applied, reference: @payment[:reference],
                                  account_id: @payment[:account_id])
        sale.update!(paid_amount: sale.paid_amount.to_d + applied,
                     change_given: change,
                     status: sale.paid_amount.to_d + applied >= sale.total.to_d ? :paid : :partially_paid)
        transaction_date = @payment[:transaction_date] || sale.sold_at.to_date
        Sales::PartnerLedgerPoster.post_payment(sale, payment, transaction_date: transaction_date)
        Sales::Accounting.post_payment(sale, payment, transaction_date: transaction_date)
        [sale, change]
      end
    end
  end
end