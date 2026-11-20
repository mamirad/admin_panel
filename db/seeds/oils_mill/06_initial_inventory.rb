# -----------------------------------
#             MUSTARD
# ------------------------------------
musturd_seed_qty = 1000 # kg
musturd_seed_purchase_cost = 200 # per kg
musturd_seed_sale_cost = 210 # per kg

mustard_oil_qty = 1000 # kg
mustard_oil_purchase_cost = 500 # per kg
mustard_oil_sale_cost = 520 # per kg

mustard_oil_cake_qty = 1000 # kg
mustard_oil_cake_purchase_cost = 10 # per kg
mustard_oil_cake_sale_cost = 130 # per kg




# ---------------------------------------------
#             canola
# ---------------------------------------------
canola_seed_qty = 1000 # kg
canola_seed_purchase_cost = 200 # per kg
canola_seed_sale_cost = 210 # per kg

canola_oil_qty = 1000 # kg
canola_oil_purchase_cost = 520 # per kg
canola_oil_sale_cost = 550 # per kg

canola_oil_cake_qty = 1000 # kg
canola_oil_cake_purchase_cost = 10 # per kg
canola_oil_cake_sale_cost = 130 # per kg




# ---------------------------------------------------
#            cotton
# --------------------------------------------------

cotton_oil_cake_qty = 1000 # kg
cotton_oil_cake_purchase_cost = 10 # per kg
cotton_oil_cake_sale_cost = 130 # per kg





# ----------------------------------------------------
#               sesame
# ----------------------------------------------------------

sesame_oil_qty = 1000 # kg
sesame_oil_purchase_cost = 750 # per kg
sesame_oil_sale_cost = 850 # per kg

sesame_oil_cake_qty = 1000 # kg
sesame_oil_cake_purchase_cost = 10 # per kg
sesame_oil_cake_sale_cost = 130 # per kg

sesame_seed_qty = 1000 # kg
sesame_seed_purchase_cost = 200 # per kg
sesame_seed_sale_cost = 210 # per kg




# ---------------------------------------------------------------
#               Wanda
# -----------------------------------------------------------------

wanda_qty = 1000 # bag
wanda_purchase_cost = 3500 # per bag
wanda_sale_cost = 3800 # per bag

# -------------------------------------------------
#               Chokar
# --------------------------------

chokar_qty = 1000 # bag
chokar_purchase_cost = 2000 # per bag
chokar_sale_cost = 2200 # per bag
# -----------------------------------------------------




mustard_seed = Item.find_by!(sku: "SEED-MUSTARD")
mustard_oil = Item.find_by!(sku: "OIL-MUSTARD")
mustard_oil_cake = Item.find_by!(sku: "BYPRODUCT-MUSTARD-OIL-CAKE")
cotton_oil_cake = Item.find_by!(sku: "BYPRODUCT-COTTON-OIL-CAKE")
sesame_oil = Item.find_by!(sku: "OIL-SESAME")
sesame_oil_cake = Item.find_by!(sku: "BYPRODUCT-SESAME-OIL-CAKE")
sesame_seed = Item.find_by!(sku: "SEED-SESAME")
chokar = Item.find_by!(sku: "BYPRODUCT-CHOKAR")
wanda = Item.find_by!(sku: "BYPRODUCT-WANDA")
canola_seed = Item.find_by!(sku: "SEED-CANOLA")
canola_oil = Item.find_by!(sku: "OIL-CANOLA")
canola_oil_cake = Item.find_by!(sku: "BYPRODUCT-CANOLA-OIL-CAKE")

mix_warehouse = Warehouse.find_by!(code: "SOM-WH-MIX-01")
supplier = BusinessPartner.find_by!(name: "Ali Supplier")
accounts_payable = Plutus::Account.find_by!(name: "Accounts Payable")

inventory_seeds = [
  {
    item: mustard_seed,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: musturd_seed_qty,
    unit_purchase_cost: musturd_seed_purchase_cost,
    unit_sale_cost: musturd_seed_sale_cost,
    unit_of_measure: :kg,
    remaining_quantity: musturd_seed_qty,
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
    item: mustard_oil,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: mustard_oil_qty,
    unit_purchase_cost: mustard_oil_purchase_cost,
    unit_sale_cost: mustard_oil_sale_cost,
    unit_of_measure: :kg,
    remaining_quantity: mustard_oil_qty,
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
    quantity: mustard_oil_cake_qty,
    unit_purchase_cost: mustard_oil_cake_purchase_cost,
    unit_sale_cost: mustard_oil_cake_sale_cost,
    unit_of_measure: :kg,
    remaining_quantity: mustard_oil_cake_qty,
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
    item: canola_seed,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: canola_seed_qty,
    unit_purchase_cost: canola_seed_purchase_cost,
    unit_sale_cost: canola_seed_sale_cost,
    unit_of_measure: :kg,
    remaining_quantity: canola_seed_qty,
    status: :active,
    description: "Opening stock of canola seed for production and processing.",
    barcode: "SEED-CANOLA-001",
    batch_number: "CANOLA-2026-001",
    expiry_date: Date.current + 1.year,
    reorder_level: 0,
    reorder_quantity: 0,
    reserved_quantity: 0,
    transaction_date: Date.current - 10.days,
    note: "Opening canola seed purchase on credit",
    credit: accounts_payable.id
  },
  {
    item: canola_oil,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: canola_oil_qty,
    unit_purchase_cost: canola_oil_purchase_cost,
    unit_sale_cost: canola_oil_sale_cost,
    unit_of_measure: :kg,
    remaining_quantity: canola_oil_qty,
    status: :active,
    description: "Opening stock of canola oil for production and processing.",
    barcode: "OIL-CANOLA-001",
    batch_number: "CANOLA-2026-001",
    expiry_date: Date.current + 1.year,
    reorder_level: 0,
    reorder_quantity: 0,
    reserved_quantity: 0,
    transaction_date: Date.current - 10.days,
    note: "Opening canola oil purchase on credit",
    credit: accounts_payable.id
  },
  {
    item: canola_oil_cake,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: canola_oil_cake_qty,
    unit_purchase_cost: canola_oil_cake_purchase_cost,
    unit_sale_cost: canola_oil_cake_sale_cost,
    unit_of_measure: :kg,
    remaining_quantity: canola_oil_cake_qty,
    status: :active,
    description: "Opening stock of canola oil cake for production and processing.",
    barcode: "BYPRODUCT-CANOLA-OIL-CAKE-001",
    batch_number: "CANOLA-CAKE-2026-001",
    expiry_date: Date.current + 1.year,
    reorder_level: 0,
    reorder_quantity: 0,
    reserved_quantity: 0,
    transaction_date: Date.current - 10.days,
    note: "Opening canola oil cake purchase on credit",
    credit: accounts_payable.id
  },
  {
    item: cotton_oil_cake,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: cotton_oil_cake_qty,
    unit_purchase_cost: cotton_oil_cake_purchase_cost,
    unit_sale_cost: cotton_oil_cake_sale_cost,
    unit_of_measure: :kg,
    remaining_quantity: cotton_oil_cake_qty,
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
    quantity: sesame_oil_qty,
    unit_purchase_cost: sesame_oil_purchase_cost,
    unit_sale_cost: sesame_oil_sale_cost,
    unit_of_measure: :kg,
    remaining_quantity: sesame_oil_qty,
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
    item: sesame_oil_cake,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: sesame_oil_cake_qty,
    unit_purchase_cost: sesame_oil_cake_purchase_cost,
    unit_sale_cost: sesame_oil_cake_sale_cost,
    unit_of_measure: :kg,
    remaining_quantity: sesame_oil_cake_qty,
    status: :active,
    description: "Opening stock of sesame oil cake.",
    barcode: "BYPRODUCT-SESAME-OIL-CAKE-001",
    batch_number: "SESAME-CAKE-2026-001",
    expiry_date: Date.current + 1.year,
    reorder_level: 0,
    reorder_quantity: 0,
    reserved_quantity: 0,
    transaction_date: Date.current - 10.days,
    note: "Opening sesame oil cake purchase on credit",
    credit: accounts_payable.id
  },
  {
    item: sesame_seed,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: sesame_seed_qty,
    unit_purchase_cost: sesame_seed_purchase_cost,
    unit_sale_cost: sesame_seed_sale_cost,
    unit_of_measure: :kg,
    remaining_quantity: sesame_seed_qty,
    status: :active,
    description: "Opening stock of sesame seed for production and processing.",
    barcode: "SEED-SESAME-001",
    batch_number: "SESAME-2026-001",
    expiry_date: Date.current + 1.year,
    reorder_level: 0,
    reorder_quantity: 0,
    reserved_quantity: 0,
    transaction_date: Date.current - 10.days,
    note: "Opening sesame seed purchase on credit",
    credit: accounts_payable.id
  },
  {
    item: chokar,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: chokar_qty,
    unit_purchase_cost: chokar_purchase_cost,
    unit_sale_cost: chokar_sale_cost,
    unit_of_measure: :bag,
    remaining_quantity: chokar_qty,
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
  },
  {
    item: wanda,
    warehouse: mix_warehouse,
    business_partner: supplier,
    transaction_type: :purchase,
    quantity: wanda_qty,
    unit_purchase_cost: wanda_purchase_cost,
    unit_sale_cost: wanda_sale_cost,
    unit_of_measure: :bag,
    remaining_quantity: wanda_qty,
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
]

inventory_seeds.each do |attrs|
  next if Inventory.exists?(item: attrs[:item], warehouse: attrs[:warehouse], batch_number: attrs[:batch_number], note: attrs[:note])

  inventory = Inventory.new(attrs)
  inventory.save!
end

puts "Seeded inventory records successfully."
