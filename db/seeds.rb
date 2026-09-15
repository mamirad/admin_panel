[
	["Inventory", "Plutus::Asset"],
	["Cash", "Plutus::Asset"],
	["Bank Account 1", "Plutus::Asset"],
	["Bank Account 2", "Plutus::Asset"],
	["Mobile Wallet", "Plutus::Asset"],
	["Accounts Payable", "Plutus::Liability"],
	["Accounts Receivable", "Plutus::Asset"],
	["COGS", "Plutus::Expense"],
	["Sales Revenue", "Plutus::Revenue"],
	["Work In Progress", "Plutus::Asset"],
	["Inventory Adjustment", "Plutus::Expense"],
	["Opening Balance Equity", "Plutus::Equity"]
].each do |name, type|
	Plutus::Account.find_or_create_by!(name: name, type: type)
end

User.find_or_create_by!(email: "admin@accounts.com", role: :admin) do |user|
  user.password = "123456"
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
  { code: "SOM-WH-MIX-01",  name: "Mixed Goods Warehouse",      warehouse_type: :mix,      status: :active },
  { code: "SOM-WH-RAW-01",  name: "Raw Materials Warehouse",   warehouse_type: :raw,      status: :active },
  { code: "SOM-WH-WIP-01",  name: "Work In Progress Store",     warehouse_type: :wip,      status: :active },
  { code: "SOM-WH-FIN-01",  name: "Finished Goods Warehouse",   warehouse_type: :finished, status: :active },
  { code: "SOM-WH-EXP-01",  name: "Export Bonded Warehouse",    warehouse_type: :export,   status: :active },
].each do |attrs|
  warehouse = Warehouse.find_or_initialize_by(code: attrs[:code])
  warehouse.assign_attributes(attrs)
  warehouse.save!
  puts "#{warehouse.persisted? ? 'Upserted' : 'Failed'}: #{warehouse.code} - #{warehouse.name}"
end

puts "Seeded #{Warehouse.count} warehouses."

supplier = BusinessPartner.find_by!(name: "Al-Noor Seeds Supplier")
customer = BusinessPartner.find_by!(name: "City Wholesale Customer")
raw_warehouse = Warehouse.find_by!(code: "SOM-WH-RAW-01")
finished_warehouse = Warehouse.find_by!(code: "SOM-WH-FIN-01")
mustard_seed = Item.find_by!(sku: "SEED-MUSTARD")
mustard_oil = Item.find_by!(sku: "OIL-MUSTARD")
cash = Plutus::Account.find_by!(name: "Cash")
accounts_payable = Plutus::Account.find_by!(name: "Accounts Payable")

inventory_seeds = [
	{
		item: mustard_seed,
		warehouse: raw_warehouse,
		business_partner: supplier,
		transaction_type: :purchase,
		quantity: 1_000,
		unit_purchase_cost: 180,
		unit_sale_cost: 200,
		transaction_date: Date.current,
		note: "Opening mustard seed purchase on credit",
		credit: accounts_payable.id
	},
	{
		item: mustard_oil,
		warehouse: finished_warehouse,
		business_partner: customer,
		transaction_type: :sale,
		quantity: 100,
		unit_purchase_cost: 250,
		unit_sale_cost: 400,
		transaction_date: Date.current,
		note: "Opening mustard oil cash sale",
		credit: cash.id
	}
]

inventory_seeds.each do |attrs|
	next if Inventory.exists?(item: attrs[:item], business_partner: attrs[:business_partner], note: attrs[:note])

	inventory = Inventory.new(attrs)
	inventory.save!
end
