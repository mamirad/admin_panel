module Pricing
  class Verify
    class << self
      def call(payload)
        return [false, "payload is missing sales"] unless payload.is_a?(Hash) && payload[:sales].is_a?(Array)

        payload[:sales].each do |sale|
          result = verify_sale(sale)
          return [false, result] unless result == true
        end

        [true, nil]
      end

      private

      def verify_sale(sale)
        return "sale payload missing client_uuid" unless sale[:client_uuid].present?
        return "sale payload missing lines" unless sale[:lines].is_a?(Array)

        subtotal = 0.to_d
        discount_total = 0.to_d
        tax_total = 0.to_d
        total = 0.to_d
        paid_total = 0.to_d

        sale[:lines].each do |line|
          line_total = BigDecimal(line[:gross_total].to_s)
          subtotal += line_total

          line_discount = BigDecimal(line[:discount].to_s)
          line_tax = BigDecimal(line[:tax_amount].to_s)
          line_total_final = BigDecimal(line[:line_total].to_s)

          discount_total += line_discount
          tax_total += line_tax
          total += line_total_final

          return "line discount is negative" if line_discount.negative?
          return "line tax is negative" if line_tax.negative?
          return "line total is negative" if line_total_final.negative?
          return "line discount exceeds gross total" if line_discount > line_total
          return "line total mismatch" if (line_total - line_discount + line_tax).round(2) != line_total_final.round(2)
        end

        payment_total = sale[:payments].to_a.sum { |p| BigDecimal(p[:amount].to_s) }
        paid_total = payment_total

        return "paid amount exceeds total" if paid_total > BigDecimal(sale[:total].to_s)
        return "subtotal mismatch" if subtotal.round(2) != BigDecimal(sale[:subtotal].to_s).round(2)
        return "discount mismatch" if discount_total.round(2) != BigDecimal(sale[:discount].to_s).round(2)
        return "tax mismatch" if tax_total.round(2) != BigDecimal(sale[:tax].to_s).round(2)
        return "total mismatch" if total.round(2) != BigDecimal(sale[:total].to_s).round(2)
        return "negative amounts" if [sale[:subtotal], sale[:discount], sale[:tax], sale[:total], sale[:paid_amount]].any? { |v| BigDecimal(v.to_s) < 0 }

        true
      end
    end
  end
end
