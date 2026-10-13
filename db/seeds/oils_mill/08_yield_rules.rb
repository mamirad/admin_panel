mustard_seed = Item.find_by!(sku: "SEED-MUSTARD")
mustard_oil = Item.find_by!(sku: "OIL-MUSTARD")
mustard_oil_cake = Item.find_by!(sku: "BYPRODUCT-MUSTARD-OIL-CAKE")

ProductionYieldRule.find_or_create_by!(input_item: mustard_seed, output_item: mustard_oil) do |rule|
  rule.expected_ratio = 0.3250
  rule.sale_price = 520
  rule.cost = 200
  rule.output_category = :main_product
end

ProductionYieldRule.find_or_create_by!(input_item: mustard_seed, output_item: mustard_oil_cake) do |rule|
  rule.expected_ratio = 0.6500
  rule.sale_price = 170
  rule.cost = 120
  rule.output_category = :byproduct
end

ProductionYieldRule.find_or_create_by!(input_item: mustard_seed, output_item: Item.find_by!(sku: "BYPRODUCT-WANDA")) do |rule|
  rule.expected_ratio = 0.0250
  rule.sale_price = 50
  rule.cost = 15
  rule.output_category = :waste
end