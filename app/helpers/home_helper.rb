module HomeHelper
  def top_product_quantity(quantity, unit_of_measure)
    quantity = quantity.to_d
    unit_of_measure = unit_of_measure.to_s
    if unit_of_measure == "kg" && quantity >= 40
      maunds, remaining_kg = quantity.divmod(40)
      parts = []
      parts << "#{number_with_precision(maunds, precision: 0)} maund" if maunds.positive?
      if remaining_kg.positive?
        parts << "#{number_with_precision(remaining_kg, precision: 3, strip_insignificant_zeros: true)} kg"
      end
      parts.join(" ")
    else
      amount = number_with_precision(quantity, precision: 3, strip_insignificant_zeros: true)
      unit_of_measure.present? ? "#{amount} #{unit_of_measure}" : amount
    end
  end
end
