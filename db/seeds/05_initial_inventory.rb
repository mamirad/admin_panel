# db/seeds/05_initial_inventory.rb
# ==============================================================================
# INITIAL INVENTORY FOR MANUFACTURING COMPANY
# ==============================================================================
#
# WHAT DOES THIS DO?
# ------------------
# When you start your business, you have some inventory already.
# This file creates the ACCOUNTING ENTRIES to record that inventory.
#
# WHY IS THIS IMPORTANT?
# ----------------------
# Having 50 chairs in your Product table means nothing to accounting!
# We need to record the VALUE of that inventory in the asset accounts.
#
# ACCOUNTING ENTRIES:
# -------------------
# When you have initial inventory, you need to record where it came from:
#
# Option 1: Owner invested inventory
#   Debit: Inventory (Asset increases)
#   Credit: Owner's Capital (Equity increases)
#
# Option 2: You purchased inventory
#   Debit: Inventory (Asset increases)
#   Credit: Cash (Asset decreases)
#
# This file uses Option 1 (Owner's investment)
# ==============================================================================

puts "\n📦 STEP 5: Recording Initial Inventory Values..."
puts "=" * 80

# ==============================================================================
# VALIDATION - CHECK IF PREVIOUS STEPS ARE COMPLETE
# ==============================================================================

puts "\n🔍 Validating previous steps..."

# Check if accounts exist
finished_goods = Plutus::Account.find_by(name: 'Inventory - Finished Goods')
raw_materials = Plutus::Account.find_by(name: 'Inventory - Raw Materials')
owners_capital = Plutus::Account.find_by(name: "Owner's Capital")

unless finished_goods && raw_materials && owners_capital
  puts "\n❌ ERROR: Required accounts not found!"
  puts "  Please run previous seed files first:"
  puts "  1. rails db:seed # or rails db:seed:chart_of_accounts"
  exit
end

# Check if products exist
unless Product.exists?
  puts "\n❌ ERROR: No products found!"
  puts "  Please run: rails db:seed # or rails db:seed:products"
  exit
end

puts "  ✓ All accounts found"
puts "  ✓ Products found: #{Product.count}"

# ==============================================================================
# CHECK CURRENT INVENTORY BALANCES
# ==============================================================================

puts "\n📊 Current Inventory Account Balances (Before):"
puts "  • Finished Goods: $#{finished_goods.balance.round(2)}"
puts "  • Raw Materials: $#{raw_materials.balance.round(2)}"
puts "  • Total: $#{(finished_goods.balance + raw_materials.balance).round(2)}"

if finished_goods.balance > 0 || raw_materials.balance > 0
  puts "\n⚠️  Warning: Inventory accounts already have balances!"
  puts "  This might mean initial inventory was already recorded."
  puts "  Continue? (Ctrl+C to cancel, or wait 5 seconds)"
  sleep 5
end

# ==============================================================================
# RECORD INITIAL INVENTORY - FINISHED GOODS
# ==============================================================================

puts "\n💰 Recording Initial Finished Goods Inventory..."
puts "-" * 80

finished_products = Product.where(
  product_type: 'finished_good',
  track_inventory: true
).where('current_stock > 0')

total_finished_goods_value = 0

finished_products.each do |product|
  inventory_value = product.current_stock * product.cost_price
  total_finished_goods_value += inventory_value
  
  puts "\n  📦 #{product.name}"
  puts "     Quantity: #{product.current_stock} units"
  puts "     Cost per unit: $#{product.cost_price}"
  puts "     Total value: $#{inventory_value.round(2)}"
end

if total_finished_goods_value > 0
  puts "\n  Creating accounting entry for Finished Goods..."
  
  entry = Plutus::Entry.create!(
    description: "Initial inventory - Finished Goods (Owner's investment)",
    date: Date.today,
    debits: [
      {
        account_name: 'Inventory - Finished Goods',
        amount: total_finished_goods_value
      }
    ],
    credits: [
      {
        account_name: "Owner's Capital",
        amount: total_finished_goods_value
      }
    ]
  )
  
  puts "  ✓ Entry created successfully!"
  puts "  ✓ Entry ID: #{entry.id}"
  puts "  ✓ Total Finished Goods Value: $#{total_finished_goods_value.round(2)}"
else
  puts "  ℹ️  No finished goods inventory to record"
end

# ==============================================================================
# RECORD INITIAL INVENTORY - RAW MATERIALS
# ==============================================================================

puts "\n🔧 Recording Initial Raw Materials Inventory..."
puts "-" * 80

raw_material_products = Product.where(
  product_type: 'raw_material',
  track_inventory: true
).where('current_stock > 0')

total_raw_materials_value = 0

raw_material_products.each do |product|
  inventory_value = product.current_stock * product.cost_price
  total_raw_materials_value += inventory_value
  
  puts "\n  🔩 #{product.name}"
  puts "     Quantity: #{product.current_stock} #{product.unit_of_measure || 'units'}"
  puts "     Cost per unit: $#{product.cost_price}"
  puts "     Total value: $#{inventory_value.round(2)}"
end

if total_raw_materials_value > 0
  puts "\n  Creating accounting entry for Raw Materials..."
  
  entry = Plutus::Entry.create!(
    description: "Initial inventory - Raw Materials (Owner's investment)",
    date: Date.today,
    debits: [
      {
        account_name: 'Inventory - Raw Materials',
        amount: total_raw_materials_value
      }
    ],
    credits: [
      {
        account_name: "Owner's Capital",
        amount: total_raw_materials_value
      }
    ]
  )
  
  puts "  ✓ Entry created successfully!"
  puts "  ✓ Entry ID: #{entry.id}"
  puts "  ✓ Total Raw Materials Value: $#{total_raw_materials_value.round(2)}"
else
  puts "  ℹ️  No raw materials inventory to record"
end

# ==============================================================================
# SUMMARY & VERIFICATION
# ==============================================================================

puts "\n" + "=" * 80
puts "✅ INITIAL INVENTORY RECORDED!"
puts "=" * 80

# Reload accounts to get updated balances
finished_goods.reload
raw_materials.reload
owners_capital.reload

total_inventory_value = total_finished_goods_value + total_raw_materials_value

puts "\n📊 Updated Account Balances:"
puts "  • Finished Goods Inventory: $#{finished_goods.balance.round(2)}"
puts "  • Raw Materials Inventory: $#{raw_materials.balance.round(2)}"
puts "  • Total Inventory (Assets): $#{(finished_goods.balance + raw_materials.balance).round(2)}"
puts ""
puts "  • Owner's Capital (Equity): $#{owners_capital.balance.round(2)}"

puts "\n✅ VERIFICATION:"
puts "  Calculated Total: $#{total_inventory_value.round(2)}"
puts "  Actual in Accounts: $#{(finished_goods.balance + raw_materials.balance).round(2)}"

if (finished_goods.balance + raw_materials.balance).round(2) == total_inventory_value.round(2)
  puts "  ✓ BALANCED! Numbers match perfectly."
else
  puts "  ⚠️  WARNING: Numbers don't match! Check entries."
end

# ==============================================================================
# DETAILED BREAKDOWN
# ==============================================================================

puts "\n📋 Inventory Breakdown by Product:"
puts "=" * 80

puts "\nFINISHED GOODS:"
finished_products.each do |product|
  value = product.current_stock * product.cost_price
  puts "  • #{product.name.ljust(35)} #{product.current_stock.to_s.rjust(5)} units × $#{product.cost_price.to_s.rjust(8)} = $#{value.round(2).to_s.rjust(10)}"
end
puts "  #{'-' * 78}"
puts "  #{'TOTAL FINISHED GOODS:'.ljust(52)} $#{total_finished_goods_value.round(2).to_s.rjust(10)}"

puts "\nRAW MATERIALS:"
raw_material_products.each do |product|
  value = product.current_stock * product.cost_price
  unit = product.unit_of_measure || 'units'
  puts "  • #{product.name.ljust(35)} #{product.current_stock.to_s.rjust(5)} #{unit.ljust(5)} × $#{product.cost_price.to_s.rjust(8)} = $#{value.round(2).to_s.rjust(10)}"
end
puts "  #{'-' * 78}"
puts "  #{'TOTAL RAW MATERIALS:'.ljust(52)} $#{total_raw_materials_value.round(2).to_s.rjust(10)}"

puts "\n  #{'=' * 78}"
puts "  #{'TOTAL INVENTORY VALUE:'.ljust(52)} $#{total_inventory_value.round(2).to_s.rjust(10)}"

# ==============================================================================
# ACCOUNTING EXPLANATION
# ==============================================================================

puts "\n" + "=" * 80
puts "📚 WHAT JUST HAPPENED (Accounting Explanation):"
puts "=" * 80

puts "\n1️⃣  JOURNAL ENTRIES CREATED:"

if total_finished_goods_value > 0
  puts "\n   Entry #1 - Finished Goods Inventory:"
  puts "     Debit:  Inventory - Finished Goods    $#{total_finished_goods_value.round(2)}"
  puts "     Credit: Owner's Capital               $#{total_finished_goods_value.round(2)}"
  puts "     → This increases your ASSETS (inventory)"
  puts "     → This increases your EQUITY (owner's investment)"
end

if total_raw_materials_value > 0
  puts "\n   Entry #2 - Raw Materials Inventory:"
  puts "     Debit:  Inventory - Raw Materials     $#{total_raw_materials_value.round(2)}"
  puts "     Credit: Owner's Capital               $#{total_raw_materials_value.round(2)}"
  puts "     → This increases your ASSETS (raw materials)"
  puts "     → This increases your EQUITY (owner's investment)"
end

puts "\n2️⃣  BALANCE SHEET IMPACT:"
puts "     ASSETS side:"
puts "       • Inventory increased by $#{total_inventory_value.round(2)}"
puts ""
puts "     EQUITY side:"
puts "       • Owner's Capital increased by $#{total_inventory_value.round(2)}"
puts ""
puts "     ✓ Both sides increased equally (stays balanced!)"

puts "\n3️⃣  WHAT THIS MEANS:"
puts "     • Your accounting system now knows you have $#{total_inventory_value.round(2)} in inventory"
puts "     • This inventory is recorded as an ASSET"
puts "     • It came from the owner's investment (EQUITY)"
puts "     • When you SELL these products, they'll move from inventory to COGS"

# ==============================================================================
# HOW TO CHECK YOUR ASSETS
# ==============================================================================

puts "\n" + "=" * 80
puts "🔍 HOW TO CHECK YOUR ASSETS:"
puts "=" * 80

puts "\nIn Rails Console (rails c):"
puts ""
puts "  # Check individual inventory accounts:"
puts "  finished = Plutus::Account.find_by(name: 'Inventory - Finished Goods')"
puts "  puts \"Finished Goods: $\#{finished.balance}\""
puts ""
puts "  raw = Plutus::Account.find_by(name: 'Inventory - Raw Materials')"
puts "  puts \"Raw Materials: $\#{raw.balance}\""
puts ""
puts "  # Check all assets:"
puts "  total = Plutus::Asset.all.sum { |a| a.balance }"
puts "  puts \"Total Assets: $\#{total}\""
puts ""
puts "  # See all entries:"
puts "  Plutus::Entry.all.each do |entry|"
puts "    puts entry.description"
puts "    puts \"  Amount: $\#{entry.amount}\""
puts "  end"

# ==============================================================================
# NEXT STEPS
# ==============================================================================

puts "\n" + "=" * 80
puts "🎯 NEXT STEPS:"
puts "=" * 80
puts "  ✓ Step 1: Chart of Accounts created"
puts "  ✓ Step 2: Company Settings (if you have it)"
puts "  ✓ Step 3: Tax Rates created"
puts "  ✓ Step 4: Products created"
puts "  ✓ Step 5: Initial Inventory recorded"
puts ""
puts "  Next:"
puts "  6. Create Customers (for sales)"
puts "  7. Create Suppliers (for purchasing raw materials)"
puts "  8. Record your first SALE:"
puts "     • Customer buys Office Chair for $100"
puts "     • System automatically:"
puts "       - Records revenue: $100"
puts "       - Records tax: $10"
puts "       - Removes from inventory: $60"
puts "       - Records COGS: $60"
puts "     • Your profit: $40"

puts "\n✅ Initial inventory setup complete!"
puts "=" * 80