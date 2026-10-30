module Sales
  class AllocatePartnerPayment
    class Error < StandardError; end

    def initialize(business_partner:, user:, amount:, transaction_date:, account:, note:, sale_id: nil)
      @business_partner = business_partner
      @user = user
      @amount = amount.to_d
      @transaction_date = transaction_date
      @account = account
      @note = note
      @sale_id = sale_id.presence
    end

    def call
      raise Error, "Payment amount must be greater than zero" unless @amount.positive?
      raise Error, "Select a valid cash or bank account" unless @account&.type == "Plutus::Asset"

      unapplied_amount = nil
      ActiveRecord::Base.transaction do
        open_sales = @business_partner.sales
          .where(status: %i[unpaid partially_paid])
          .where("total > paid_amount")
          .order(:sold_at, :id)
          .lock
          .to_a

        selected_sale = open_sales.find { |sale| sale.id.to_s == @sale_id }
        raise Error, "Selected sale is not outstanding for this customer" if @sale_id && selected_sale.nil?

        sales = [selected_sale, *open_sales.reject { |sale| sale == selected_sale }].compact
        remaining_amount = @amount

        sales.each do |sale|
          break unless remaining_amount.positive?

          applied_amount = [remaining_amount, sale.balance_due.to_d].min
          Sales::AddPayment.new(
            sale: sale,
            user: @user,
            payment: {
              amount: applied_amount,
              payment_method: @account.name,
              account_id: @account.id,
              transaction_date: @transaction_date
            }
          ).call
          remaining_amount -= applied_amount
        end

        if remaining_amount.positive?
          PartnerTransaction.create!(
            business_partner: @business_partner,
            transaction_type: :payment,
            debit: 0,
            credit: remaining_amount,
            transaction_date: @transaction_date,
            account: @account,
            note: [@note.presence, "Unapplied customer credit"].compact.join(" - ")
          )
        end

        unapplied_amount = remaining_amount
      end

      unapplied_amount
    end
  end
end
