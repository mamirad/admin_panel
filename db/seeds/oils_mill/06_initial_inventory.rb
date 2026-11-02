mustard_seed = Item.find_by!(sku: "SEED-MUSTARD")
mustard_oil = Item.find_by!(sku: "OIL-MUSTARD")
mustard_oil_cake = Item.find_by!(sku: "BYPRODUCT-MUSTARD-OIL-CAKE")
cotton_oil_cake = Item.find_by!(sku: "BYPRODUCT-COTTON-OIL-CAKE")
sesame_oil = Item.find_by!(sku: "OIL-SESAME")
chokar = Item.find_by!(sku: "BYPRODUCT-CHOKAR")
wanda = Item.find_by!(sku: "BYPRODUCT-WANDA")
mix_warehouse = Warehouse.find_by!(code: "SOM-WH-MIX-01")
supplier = BusinessPartner.find_by!(name: "Ali Supplier")
accounts_payable = Plutus::Account.find_by!(name: "Accounts Payable")

inventory_seeds = [
  {
    item: mustard_seed,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: 1000,
    unit_purchase_cost: 200,
    unit_sale_cost: 210,
    unit_of_measure: :kg,
    remaining_quantity: 1_000,
    status: :active,
    description: "Opening stock of mustard seed for production and processing.",
    barcode: "SEED-MUSTARD-001",
    batch_number: "MUSTARD-2026-001",
    expiry_date: Date.current + 1.year,
    reorder_level: 0,
    reorder_quantity: 0,
    reserved_quantity: 0,
    transaction_date: Date.current - 10.days,
    note: "Opening mustard seed purchase on credit",
    credit: accounts_payable.id
  },
  
  {
    item: wanda,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: 1000,
    unit_purchase_cost: 3500,
    unit_sale_cost: 3750,
    unit_of_measure: :bag,
    remaining_quantity: 1_000,
    status: :active,
    description: "Opening stock of wanda for production and processing.",
    barcode: "BYPRODUCT-WANDA-001",
    batch_number: "WANDA-2026-001",
    expiry_date: Date.current + 1.year,
    reorder_level: 0,
    reorder_quantity: 0,
    reserved_quantity: 0,
    transaction_date: Date.current - 10.days,
    note: "Opening wanda purchase on credit",
    credit: accounts_payable.id
  },
  {
    item: mustard_oil,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: 1000,
    unit_purchase_cost: 500,
    unit_sale_cost: 520,
    unit_of_measure: :kg,
    remaining_quantity: 1_000,
    status: :active,
    description: "Opening stock of mustard oil.",
    barcode: "OIL-MUSTARD-001",
    batch_number: "MUSTARD-OIL-2026-001",
    expiry_date: Date.current + 1.year,
    reorder_level: 0,
    reorder_quantity: 0,
    reserved_quantity: 0,
    transaction_date: Date.current - 10.days,
    note: "Opening mustard oil purchase on credit",
    credit: accounts_payable.id
  },
  {
    item: mustard_oil_cake,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: 1000,
    unit_purchase_cost: 10,
    unit_sale_cost: 130,
    unit_of_measure: :kg,
    remaining_quantity: 1_000,
    status: :active,
    description: "Opening stock of mustard oil cake.",
    barcode: "BYPRODUCT-MUSTARD-OIL-CAKE-001",
    batch_number: "MUSTARD-CAKE-2026-001",
    expiry_date: Date.current + 1.year,
    reorder_level: 0,
    reorder_quantity: 0,
    reserved_quantity: 0,
    transaction_date: Date.current - 10.days,
    note: "Opening mustard oil cake purchase on credit",
    credit: accounts_payable.id
  },
  {
    item: cotton_oil_cake,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: 1000,
    unit_purchase_cost: 100,
    unit_sale_cost: 105,
    unit_of_measure: :kg,
    remaining_quantity: 1_000,
    status: :active,
    description: "Opening stock of cotton oil cake.",
    barcode: "BYPRODUCT-COTTON-OIL-CAKE-001",
    batch_number: "COTTON-CAKE-2026-001",
    expiry_date: Date.current + 1.year,
    reorder_level: 0,
    reorder_quantity: 0,
    reserved_quantity: 0,
    transaction_date: Date.current - 10.days,
    note: "Opening cotton oil cake purchase on credit",
    credit: accounts_payable.id
  },
  {
    item: sesame_oil,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: 1000,
    unit_purchase_cost: 800,
    unit_sale_cost: 850,
    unit_of_measure: :kg,
    remaining_quantity: 1_000,
    status: :active,
    description: "Opening stock of sesame oil.",
    barcode: "OIL-SESAME-001",
    batch_number: "SESAME-OIL-2026-001",
    expiry_date: Date.current + 1.year,
    reorder_level: 0,
    reorder_quantity: 0,
    reserved_quantity: 0,
    transaction_date: Date.current - 10.days,
    note: "Opening sesame oil purchase on credit",
    credit: accounts_payable.id
  },
  {
    item: chokar,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: 1000,
    unit_purchase_cost: 120,
    unit_sale_cost: 170,
    unit_of_measure: :bag,
    remaining_quantity: 1_000,
    status: :active,
    description: "Opening stock of chokar.",
    barcode: "BYPRODUCT-CHOKAR-001",
    batch_number: "CHOKAR-2026-001",
    expiry_date: Date.current + 1.year,
    reorder_level: 0,
    reorder_quantity: 0,
    reserved_quantity: 0,
    transaction_date: Date.current - 10.days,
    note: "Opening chokar purchase on credit",
    credit: accounts_payable.id
  }
]

inventory_seeds.each do |attrs|
  next if Inventory.exists?(item: attrs[:item], warehouse: attrs[:warehouse], batch_number: attrs[:batch_number], note: attrs[:note])

  inventory = Inventory.new(attrs)
  inventory.save!
end

puts "Seeded inventory records successfully."
