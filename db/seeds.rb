
User.find_or_create_by!(email: "admin@accounts.com", role: :admin) do |user|
  user.password = "123456"
end
[
	["Inventory", "Plutus::Asset"],
	["Cash", "Plutus::Asset"],
  ["JazzCash", "Plutus::Asset"],
  ["Easypaisa", "Plutus::Asset"],
  ["Card", "Plutus::Asset"],
	["Bank Account 1", "Plutus::Asset"],
	["Bank Account 2", "Plutus::Asset"],
	["Mobile Wallet", "Plutus::Asset"],
	["Accounts Payable", "Plutus::Liability"],
	["Accounts Receivable", "Plutus::Asset"],
	["Sales Revenue", "Plutus::Revenue"],
  ["Sales Discounts", "Plutus::Revenue"],
  ["Sales Tax Payable", "Plutus::Liability"],
  ["Cost of Goods Sold", "Plutus::Expense"],
	["Work In Progress", "Plutus::Asset"],
	["Inventory Adjustment", "Plutus::Expense"],
	["Opening Balance Equity", "Plutus::Equity"]
].each do |name, type|
	Plutus::Account.find_or_create_by!(name: name, type: type)
end

[
	["Mustard Seed", "SEED-MUSTARD", :raw_material, :kg],
  ["Mustard Oil", "OIL-MUSTARD", :finished_good, :kg],
  ["Mustard Oil Cake", "BYPRODUCT-MUSTARD-OIL-CAKE", :finished_good, :kg],
	["Cottonseed", "SEED-COTTON", :raw_material, :kg],
	["Cottonseed Oil", "OIL-COTTON", :finished_good, :kg],
	["Cotton Oil Cake", "BYPRODUCT-COTTON-OIL-CAKE", :finished_good, :kg],
	["Wanda", "BYPRODUCT-WANDA", :finished_good, :kg],
	["Chokar", "BYPRODUCT-CHOKAR", :finished_good, :kg]
].each do |name, sku, product_kind, unit_of_measure|
	Item.find_or_create_by!(sku: sku) do |item|
		item.name = name
		item.product_kind = product_kind
		item.unit_of_measure = unit_of_measure
		item.valuation_method = :fifo
		item.status = :active
	end
end

[
	{ name: "Al-Noor Seeds Supplier", partner_type: :supplier, phone: "0300-0000001" },
	{ name: "Green Fields Supplier", partner_type: :supplier, phone: "0300-0000002" },
	{ name: "City Wholesale Customer", partner_type: :customer, phone: "0300-0000003" },
	{ name: "Fresh Foods Customer", partner_type: :customer, phone: "0300-0000004" }
].each do |attrs|
	partner = BusinessPartner.find_or_initialize_by(name: attrs[:name])
	partner.assign_attributes(attrs.merge(status: :active))
	partner.save!
end

[
  { code: "SOM-WH-MIX-01",  name: "Mixed Goods Warehouse",      warehouse_type: :mix,      status: :active },
  # { code: "SOM-WH-RAW-01",  name: "Raw Materials Warehouse",   warehouse_type: :raw,      status: :active },
  # { code: "SOM-WH-WIP-01",  name: "Work In Progress Store",     warehouse_type: :wip,      status: :active },
  # { code: "SOM-WH-FIN-01",  name: "Finished Goods Warehouse",   warehouse_type: :finished, status: :active },
  # { code: "SOM-WH-EXP-01",  name: "Export Bonded Warehouse",    warehouse_type: :export,   status: :active },
].each do |attrs|
  warehouse = Warehouse.find_or_initialize_by(code: attrs[:code])
  warehouse.assign_attributes(attrs)
  warehouse.save!
  puts "#{warehouse.persisted? ? 'Upserted' : 'Failed'}: #{warehouse.code} - #{warehouse.name}"
end

puts "Seeded #{Warehouse.count} warehouses."

supplier = BusinessPartner.find_by!(name: "Al-Noor Seeds Supplier")
# raw_warehouse = Warehouse.find_by!(code: "SOM-WH-RAW-01")
# finished_warehouse = Warehouse.find_by!(code: "SOM-WH-FIN-01")
mix_warehouse = Warehouse.find_by!(code: "SOM-WH-MIX-01")

accounts_payable = Plutus::Account.find_by!(name: "Accounts Payable")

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

inventory_seeds = [
  # {
  #   item: mustard_seed,
  #   warehouse: mix_warehouse,
  #   business_partner: supplier,
  #   transaction_type: :purchase,
  #   quantity: 1_000,
  #   unit_purchase_cost: 1,
  #   unit_sale_cost: 210,
  #   unit_of_measure: :kg,
  #   remaining_quantity: 1_000,
  #   status: :active,
  #   description: "Opening stock of mustard seed for production and processing.",
  #   barcode: "SEED-MUSTARD-001",
  #   batch_number: "MUSTARD-2026-001",
  #   expiry_date: Date.current + 1.year,
  #   reorder_level: 250,
  #   reorder_quantity: 500,
  #   reserved_quantity: 50,
  #   transaction_date: Date.current - 10.days,
  #   note: "Opening mustard seed purchase on credit",
  #   credit: accounts_payable.id
  # },
  # {
  #   item: mustard_oil,
  #   warehouse: mix_warehouse,
  #   business_partner: supplier,
  #   transaction_type: :purchase,
  #   quantity: 200,
  #   remaining_quantity: 200,
  #   unit_purchase_cost: 1,
  #   unit_sale_cost: 520,
  #   unit_of_measure: :kg,
  #   status: :active,
  #   description: "Finished goods opening balance for mustard oil.",
  #   barcode: "OIL-MUSTARD-OPEN-001",
  #   batch_number: "OIL-MUSTARD-2026-001",
  #   expiry_date: Date.current + 180.days,
  #   reorder_level: 75,
  #   reorder_quantity: 150,
  #   reserved_quantity: 20,
  #   transaction_date: Date.current - 15.days,
  #   note: "Opening mustard oil stock",
  #   credit: accounts_payable.id
  # },
  # {
  #   item: mustard_oil_cake,
  #   warehouse: mix_warehouse,
  #   business_partner: supplier,
  #   transaction_type: :purchase,
  #   quantity: 300,
  #   remaining_quantity: 300,
  #   unit_purchase_cost: 1,
  #   unit_sale_cost: 170,
  #   unit_of_measure: :kg,
  #   status: :active,
  #   description: "Opening stock of mustard oil cake by-product.",
  #   barcode: "CAKE-MUSTARD-OPEN-001",
  #   batch_number: "CAKE-MUSTARD-2026-001",
  #   expiry_date: Date.current + 120.days,
  #   reorder_level: 80,
  #   reorder_quantity: 200,
  #   reserved_quantity: 25,
  #   transaction_date: Date.current - 15.days,
  #   note: "Opening cake stock",
  #   credit: accounts_payable.id
  # }
]

inventory_seeds.each do |attrs|
  next if Inventory.exists?(item: attrs[:item], warehouse: attrs[:warehouse], batch_number: attrs[:batch_number], note: attrs[:note])

  inventory = Inventory.new(attrs)
  inventory.save!
end

# ProductionRun.find_or_create_by!(
#   inventory: Inventory.find_by(batch_number: "MUSTARD-2026-001"),
#   status: :completed,
#   production_date: Date.current - 3.days
# ) do |run|
#   run.quantity_consumed = 400
#   run.reference_no = "PR-2026-001"
# end

# InventoryTransfer.find_or_create_by!(
#   inventory: Inventory.find_by(batch_number: "MUSTARD-2026-001"),
#   source_warehouse: raw_warehouse,
#   destination_warehouse: wip_warehouse,
#   transfer_date: Date.current - 1.day
# ) do |record|
#   record.quantity = 100
#   record.status = :completed
#   record.reference_no = "TR-2026-001"
# end

puts "Seeded inventory, production, and transfer records successfully."

mustard_oil = Item.find_by!(sku: "OIL-MUSTARD")
city_customer = BusinessPartner.find_by!(name: "City Wholesale Customer")

[
  {
    code: "WELCOME10",
    discount_type: "percent",
    value: 10,
    min_order_amount: 1_000,
    max_discount_amount: 500,
    usage_limit: 100,
    active: true
  },
  {
    code: "CITY500",
    discount_type: "amount",
    value: 500,
    min_order_amount: 5_000,
    per_customer_limit: 1,
    business_partner: city_customer,
    active: true
  }
].each do |attrs|
  code = attrs.delete(:code)
  coupon = Coupon.find_or_initialize_by(code: code)
  coupon.assign_attributes(attrs)
  coupon.save!
  puts "Upserted coupon: #{coupon.code}"
end

[
  {
    name: "Mustard Oil 10% Off",
    promo_type: "percent_off",
    scope: "product",
    product: mustard_oil,
    value: 10,
    priority: 10,
    stackable: false,
    active: true
  },
  {
    name: "Mustard Oil Buy 2 Get 1",
    promo_type: "buy_x_get_y",
    scope: "product",
    product: mustard_oil,
    buy_qty: 2,
    get_qty: 1,
    priority: 20,
    stackable: false,
    active: true
  },
  {
    name: "Orders Above 10000 Get 500 Off",
    promo_type: "amount_off",
    scope: "order",
    value: 500,
    min_order_amount: 10_000,
    priority: 5,
    stackable: false,
    active: true
  }
].each do |attrs|
  name = attrs[:name]
  promotion = Promotion.find_or_initialize_by(name: name)
  promotion.assign_attributes(attrs)
  promotion.save!
  puts "Upserted promotion: #{promotion.name}"
end
