module Sales
  class Cancel
    class Error < StandardError; end

    def initialize(sale:, user:, reason:)
      @sale = sale
      @user = user
      @reason = reason.to_s.strip
    end

    def call
      raise Error, "Cancellation reason is required" if @reason.blank?

      ActiveRecord::Base.transaction do
        sale = Sale.lock.includes(:sale_items, :coupon_redemption).find(@sale.id)
        raise Error, "Sale is already cancelled" if sale.cancelled?

        restock!(sale)
        reverse_partner_ledger!(sale)
        reverse_entries!(sale)
        release_coupon!(sale)
        sale.update!(status: :cancelled, cancel_reason: @reason,
                     cancelled_by: @user, cancelled_at: Time.current)
        sale
      end
    end

    private

    def restock!(sale)
      sale.sale_items.each do |sale_item|
        inventory = sale_item.product.fifo_inventory # Inventory.where(item_id: sale_item.product_id).order(:transaction_date, :id).lock.first
        raise Error, "No inventory batch found for #{sale_item.product.name}" unless inventory

        inventory.update!(remaining_quantity: inventory.remaining_quantity.to_d + sale_item.quantity.to_d)
      end
    end

    def reverse_entries!(sale)
      sale.plutus_entries.to_a.each do |entry|
        Plutus::Entry.create!(description: "Reversal of entry #{entry.id} for #{sale.invoice_no}",
                              commercial_document: sale,
                              debits: entry.credits.map { |amount| { account: amount.account, amount: amount.amount } },
                              credits: entry.debits.map { |amount| { account: amount.account, amount: amount.amount } })
      end
    end

    def reverse_partner_ledger!(sale)
      transactions = PartnerTransaction.where(reference_type: "Sale", reference_id: sale.id)
      if sale.payments.exists?
        transactions = transactions.or(
          PartnerTransaction.where(reference_type: "Payment", reference_id: sale.payment_ids)
        )
      end

      transactions.to_a.each do |transaction|
        PartnerTransaction.create!(
          business_partner: transaction.business_partner,
          transaction_type: :adjustment,
          debit: transaction.credit,
          credit: transaction.debit,
          transaction_date: Date.current,
          reference: sale,
          note: "Reversal of partner ledger entry #{transaction.id} and sale #{sale.invoice_no} cancellation"
        )
      end
    end

    def release_coupon!(sale)
      redemption = sale.coupon_redemption
      return unless redemption

      coupon = Coupon.lock.find(redemption.coupon_id)
      coupon.update!(used_count: [coupon.used_count - 1, 0].max)
      redemption.destroy!
    end
  end
end