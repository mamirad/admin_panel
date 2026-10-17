mustard_seed = Item.find_by!(sku: "SEED-MUSTARD")
wanda = Item.find_by!(sku: "BYPRODUCT-WANDA_29")
mix_warehouse = Warehouse.find_by!(code: "SOM-WH-MIX-01")
supplier = BusinessPartner.find_by!(name: "Ali Supplier")
accounts_payable = Plutus::Account.find_by!(name: "Accounts Payable")

inventory_seeds = [
  {
    item: mustard_seed,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: 40,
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
    quantity: 40,
    unit_purchase_cost: 200,
    unit_sale_cost: 210,
    unit_of_measure: :kg,
    remaining_quantity: 1_000,
    status: :active,
    description: "Opening stock of wanda for production and processing.",
    barcode: "BYPRODUCT-WANDA_29-001",
    batch_number: "WANDA-2026-001",
    expiry_date: Date.current + 1.year,
    reorder_level: 0,
    reorder_quantity: 0,
    reserved_quantity: 0,
    transaction_date: Date.current - 10.days,
    note: "Opening wanda purchase on credit",
    credit: accounts_payable.id
  }
]

inventory_seeds.each do |attrs|
  next if Inventory.exists?(item: attrs[:item], warehouse: attrs[:warehouse], batch_number: attrs[:batch_number], note: attrs[:note])

  inventory = Inventory.new(attrs)
  inventory.save!
end

puts "Seeded inventory records successfully."
