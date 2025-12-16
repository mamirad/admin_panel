# db/seeds/04_products.rb
# ==============================================================================
# PRODUCTS FOR MANUFACTURING COMPANY
# ==============================================================================
#
# WHAT IS A PRODUCT?
# ------------------
# A product is what your company manufactures and sells to customers.
# Each product needs:
#   1. Name & Description (what is it?)
#   2. Cost (how much does it cost us to make?)
#   3. Selling Price (how much do we sell it for?)
#   4. Tax Rate (which tax to apply?)
#   5. Inventory tracking (how many do we have?)
#
# WHY DO WE NEED THIS?
# --------------------
# Products connect to:
#   - Inventory accounts (Raw Materials, WIP, Finished Goods)
#   - Revenue accounts (Sales)
#   - Expense accounts (COGS - Cost of Goods Sold)
#   - Tax rates
#
# PRODUCT COSTING IN MANUFACTURING:
# ---------------------------------
# Product Cost = Raw Materials + Direct Labor + Manufacturing Overhead
#
# Example: Making a chair
#   Raw Materials (wood, screws): $30
#   Direct Labor (assembly): $20
#   Overhead (factory rent, utilities): $10
#   Total Cost: $60
#   Selling Price: $100
#   Profit per unit: $40
#
# ==============================================================================

puts "\n🏭 STEP 4: Creating Products for Manufacturing Company..."
puts "=" * 80

# ==============================================================================
# FIND REQUIRED ACCOUNTS & TAX RATES FROM PREVIOUS STEPS
# ==============================================================================

puts "\n🔍 Finding required accounts and tax rates..."

# Find inventory accounts (from Step 1)
raw_materials = Plutus::Account.find_by(name: 'Inventory - Raw Materials')
finished_goods = Plutus::Account.find_by(name: 'Inventory - Finished Goods')
work_in_progress = Plutus::Account.find_by(name: 'Inventory - Work in Progress (WIP)')

# Find revenue account
sales_revenue = Plutus::Account.find_by(name: 'Sales - Finished Goods')

# Find COGS account
cogs_account = Plutus::Account.find_by(name: 'Cost of Goods Sold')

# Find tax rates (from Step 3)
tax_exempt = TaxRate.find_by(code: 'EXEMPT')
tax_5_percent = TaxRate.find_by(code: 'ST5')
tax_10_percent = TaxRate.find_by(code: 'ST10')
tax_15_percent = TaxRate.find_by(code: 'ST15')

# Validation
missing_accounts = []
missing_accounts << "Inventory - Raw Materials" unless raw_materials
missing_accounts << "Inventory - Finished Goods" unless finished_goods
missing_accounts << "Sales - Finished Goods" unless sales_revenue
missing_accounts << "Cost of Goods Sold" unless cogs_account

missing_taxes = []
missing_taxes << "Tax Exempt" unless tax_exempt
missing_taxes << "Tax 10%" unless tax_10_percent

if missing_accounts.any? || missing_taxes.any?
  puts "\n❌ ERROR: Missing required data!"
  puts "\nMissing Accounts:" if missing_accounts.any?
  missing_accounts.each { |acc| puts "  ✗ #{acc}" }
  puts "\nMissing Tax Rates:" if missing_taxes.any?
  missing_taxes.each { |tax| puts "  ✗ #{tax}" }
  puts "\n⚠️  Please run previous seed files first:"
  puts "  1. rails db:seed:chart_of_accounts"
  puts "  2. rails db:seed:tax_rates"
  exit
end

puts "  ✓ All required accounts found"
puts "  ✓ All required tax rates found"

# ==============================================================================
# CHECK FOR EXISTING PRODUCTS
# ==============================================================================

if Product.exists?
  puts "\n⚠️  Products already exist. Options:"
  puts "  1. Skip creation (press Ctrl+C)"
  puts "  2. Delete existing: Product.destroy_all (then re-run)"
  puts "  Continuing in 3 seconds..."
  sleep 3
end

# ==============================================================================
# CREATE PRODUCT CATEGORIES (Optional but recommended)
# ==============================================================================

puts "\n📁 Creating Product Categories..."

furniture_category = ProductCategory.create!(
  name: 'Furniture',
  description: 'Manufactured furniture products',
  active: true
)
puts "  ✓ Furniture Category"

industrial_category = ProductCategory.create!(
  name: 'Industrial Equipment',
  description: 'Heavy-duty industrial products',
  active: true
)
puts "  ✓ Industrial Equipment Category"

custom_category = ProductCategory.create!(
  name: 'Custom Orders',
  description: 'Custom manufactured products',
  active: true
)
puts "  ✓ Custom Orders Category"

# ==============================================================================
# CREATE PRODUCTS
# ==============================================================================

puts "\n🏭 Creating Manufactured Products..."
puts "-" * 80

# -----------------------------------------------------------------------------
# PRODUCT 1: OFFICE CHAIR (Standard Product - 10% Tax)
# -----------------------------------------------------------------------------

puts "\n📦 Product 1: Office Chair"

office_chair = Product.create!(
  # Basic Information
  name: 'Executive Office Chair',
  sku: 'FUR-001',
  # SKU = Stock Keeping Unit (unique product code)
  # Format: Category-Number (FUR = Furniture)
  
  description: 'Ergonomic office chair with lumbar support, adjustable height, and armrests. Black leather finish.',
  
  category: furniture_category,
  
  # Product Type
  product_type: 'finished_good',
  # Options: 'raw_material', 'work_in_progress', 'finished_good', 'service'
  
  # Costing (How much does it cost us to make?)
  cost_price: 60.00,
  # Cost breakdown:
  #   Raw materials (wood, fabric, metal): $30
  #   Direct labor (assembly): $20
  #   Manufacturing overhead: $10
  #   Total: $60
  
  # Pricing (How much do we sell it for?)
  selling_price: 100.00,
  # Selling price should be higher than cost to make profit
  # Profit per unit = $100 - $60 = $40
  # Profit margin = ($40 / $100) × 100 = 40%
  
  # Tax
  tax_rate: tax_10_percent,
  # When sold:
  #   Product: $100
  #   Tax (10%): $10
  #   Customer pays: $110
  
  # Inventory Tracking
  track_inventory: true,
  current_stock: 50,
  # We currently have 50 chairs in finished goods inventory
  
  minimum_stock: 10,
  # Alert when stock falls below 10 units
  
  reorder_quantity: 30,
  # When stock is low, make 30 more units
  
  # Accounting Links
  inventory_account: finished_goods,
  # Where inventory value is tracked (Asset account)
  
  revenue_account: sales_revenue,
  # Where sales revenue is recorded
  
  cogs_account: cogs_account,
  # Where cost is recorded when sold
  
  # Status
  active: true,
  is_taxable: true
)

puts "  ✓ #{office_chair.name}"
puts "    SKU: #{office_chair.sku}"
puts "    Cost: $#{office_chair.cost_price} | Sell: $#{office_chair.selling_price} | Profit: $#{office_chair.selling_price - office_chair.cost_price}"
puts "    Stock: #{office_chair.current_stock} units"
puts "    Tax: #{office_chair.tax_rate.name}"

# -----------------------------------------------------------------------------
# PRODUCT 2: CONFERENCE TABLE (Luxury Product - 15% Tax)
# -----------------------------------------------------------------------------

puts "\n📦 Product 2: Conference Table"

conference_table = Product.create!(
  name: 'Premium Conference Table',
  sku: 'FUR-002',
  description: '12-person solid oak conference table with built-in cable management. 8ft x 4ft.',
  category: furniture_category,
  product_type: 'finished_good',
  
  # Higher cost due to premium materials
  cost_price: 450.00,
  # Cost breakdown:
  #   Premium oak wood: $200
  #   Hardware & accessories: $100
  #   Direct labor (6 hours × $25): $150
  #   Total: $450
  
  selling_price: 800.00,
  # Higher selling price for luxury item
  # Profit: $350 per table (44% margin)
  
  tax_rate: tax_15_percent,
  # Luxury items have higher tax (15%)
  # Customer pays: $800 + $120 tax = $920
  
  track_inventory: true,
  current_stock: 15,
  minimum_stock: 5,
  reorder_quantity: 10,
  
  inventory_account: finished_goods,
  revenue_account: sales_revenue,
  cogs_account: cogs_account,
  
  active: true,
  is_taxable: true
)

puts "  ✓ #{conference_table.name}"
puts "    SKU: #{conference_table.sku}"
puts "    Cost: $#{conference_table.cost_price} | Sell: $#{conference_table.selling_price} | Profit: $#{conference_table.selling_price - conference_table.cost_price}"
puts "    Stock: #{conference_table.current_stock} units"
puts "    Tax: #{conference_table.tax_rate.name} (Luxury item)"

# -----------------------------------------------------------------------------
# PRODUCT 3: DESK LAMP (Basic Product - 5% Tax)
# -----------------------------------------------------------------------------

puts "\n📦 Product 3: Desk Lamp"

desk_lamp = Product.create!(
  name: 'LED Desk Lamp',
  sku: 'FUR-003',
  description: 'Adjustable LED desk lamp with touch controls and USB charging port.',
  category: furniture_category,
  product_type: 'finished_good',
  
  cost_price: 15.00,
  # Low-cost item:
  #   Materials: $8
  #   Labor: $5
  #   Overhead: $2
  
  selling_price: 30.00,
  # Profit: $15 (50% margin)
  
  tax_rate: tax_5_percent,
  # Basic necessity - lower tax rate
  # Customer pays: $30 + $1.50 = $31.50
  
  track_inventory: true,
  current_stock: 200,
  minimum_stock: 50,
  reorder_quantity: 100,
  
  inventory_account: finished_goods,
  revenue_account: sales_revenue,
  cogs_account: cogs_account,
  
  active: true,
  is_taxable: true
)

puts "  ✓ #{desk_lamp.name}"
puts "    SKU: #{desk_lamp.sku}"
puts "    Cost: $#{desk_lamp.cost_price} | Sell: $#{desk_lamp.selling_price} | Profit: $#{desk_lamp.selling_price - desk_lamp.cost_price}"
puts "    Stock: #{desk_lamp.current_stock} units"
puts "    Tax: #{desk_lamp.tax_rate.name} (Basic item)"

# -----------------------------------------------------------------------------
# PRODUCT 4: INDUSTRIAL WORKBENCH (Tax Exempt for Government)
# -----------------------------------------------------------------------------

puts "\n📦 Product 4: Industrial Workbench"

workbench = Product.create!(
  name: 'Heavy-Duty Industrial Workbench',
  sku: 'IND-001',
  description: 'Steel frame workbench with tool storage. 6ft x 3ft. Load capacity: 2000 lbs.',
  category: industrial_category,
  product_type: 'finished_good',
  
  cost_price: 280.00,
  selling_price: 500.00,
  # Profit: $220 per unit
  
  tax_rate: tax_exempt,
  # Often sold to government agencies (tax exempt)
  # Customer pays: $500 (no tax)
  
  track_inventory: true,
  current_stock: 25,
  minimum_stock: 10,
  reorder_quantity: 20,
  
  inventory_account: finished_goods,
  revenue_account: sales_revenue,
  cogs_account: cogs_account,
  
  active: true,
  is_taxable: false
  # This product CAN be sold tax-exempt
)

puts "  ✓ #{workbench.name}"
puts "    SKU: #{workbench.sku}"
puts "    Cost: $#{workbench.cost_price} | Sell: $#{workbench.selling_price} | Profit: $#{workbench.selling_price - workbench.cost_price}"
puts "    Stock: #{workbench.current_stock} units"
puts "    Tax: #{workbench.tax_rate.name}"

# -----------------------------------------------------------------------------
# PRODUCT 5: CUSTOM CABINET (Made to Order)
# -----------------------------------------------------------------------------

puts "\n📦 Product 5: Custom Cabinet"

custom_cabinet = Product.create!(
  name: 'Custom Storage Cabinet',
  sku: 'CUS-001',
  description: 'Custom-built storage cabinet. Price varies based on specifications.',
  category: custom_category,
  product_type: 'finished_good',
  
  # Custom products have estimated average costs
  cost_price: 0.00,
  # Cost determined at time of quote
  
  selling_price: 0.00,
  # Price determined at time of quote
  
  tax_rate: tax_10_percent,
  
  track_inventory: false,
  # Custom products are made to order (not stocked)
  current_stock: 0,
  minimum_stock: 0,
  reorder_quantity: 0,
  
  inventory_account: finished_goods,
  revenue_account: sales_revenue,
  cogs_account: cogs_account,
  
  active: true,
  is_taxable: true,
  is_custom: true
  # Flag to indicate this is a custom product
)

puts "  ✓ #{custom_cabinet.name}"
puts "    SKU: #{custom_cabinet.sku}"
puts "    Type: Made-to-Order (no stock)"
puts "    Tax: #{custom_cabinet.tax_rate.name}"

# ==============================================================================
# CREATE RAW MATERIALS (Materials used to make products)
# ==============================================================================

puts "\n🔧 Creating Raw Materials..."
puts "-" * 80

oak_wood = Product.create!(
  name: 'Oak Wood Planks',
  sku: 'MAT-001',
  description: 'Premium oak wood planks for furniture manufacturing. Per board foot.',
  category: nil,
  product_type: 'raw_material',
  
  cost_price: 8.00,
  # How much we PAY per unit when buying from supplier
  
  selling_price: 0.00,
  # Raw materials are not sold, they're used in production
  
  tax_rate: tax_exempt,
  # Raw materials for manufacturing often tax-exempt
  
  track_inventory: true,
  current_stock: 500,
  # 500 board feet in stock
  minimum_stock: 100,
  reorder_quantity: 300,
  
  inventory_account: raw_materials,
  # Raw materials go to different inventory account
  revenue_account: sales_revenue,
  cogs_account: cogs_account,
  
  unit_of_measure: 'board_foot',
  
  active: true,
  is_taxable: false
)

puts "  ✓ #{oak_wood.name} (#{oak_wood.current_stock} #{oak_wood.unit_of_measure})"

steel_frame = Product.create!(
  name: 'Steel Frame Components',
  sku: 'MAT-002',
  description: 'Industrial grade steel frame components for workbenches and tables.',
  product_type: 'raw_material',
  
  cost_price: 25.00,
  selling_price: 0.00,
  tax_rate: tax_exempt,
  
  track_inventory: true,
  current_stock: 150,
  minimum_stock: 30,
  reorder_quantity: 100,
  
  inventory_account: raw_materials,
  revenue_account: sales_revenue,
  cogs_account: cogs_account,
  
  unit_of_measure: 'unit',
  active: true,
  is_taxable: false
)

puts "  ✓ #{steel_frame.name} (#{steel_frame.current_stock} units)"

fabric = Product.create!(
  name: 'Upholstery Fabric',
  sku: 'MAT-003',
  description: 'Premium leather upholstery fabric for chairs.',
  product_type: 'raw_material',
  
  cost_price: 12.00,
  selling_price: 0.00,
  tax_rate: tax_exempt,
  
  track_inventory: true,
  current_stock: 300,
  minimum_stock: 50,
  reorder_quantity: 200,
  
  inventory_account: raw_materials,
  revenue_account: sales_revenue,
  cogs_account: cogs_account,
  
  unit_of_measure: 'yard',
  active: true,
  is_taxable: false
)

puts "  ✓ #{fabric.name} (#{fabric.current_stock} yards)"

# ==============================================================================
# SUMMARY & EXAMPLES
# ==============================================================================

puts "\n" + "=" * 80
puts "✅ PRODUCTS CREATED SUCCESSFULLY!"
puts "=" * 80

puts "\n📊 Product Summary:"
puts "  • Total Products: #{Product.count}"
puts "  • Finished Goods: #{Product.where(product_type: 'finished_good').count}"
puts "  • Raw Materials: #{Product.where(product_type: 'raw_material').count}"
puts "  • Active Products: #{Product.where(active: true).count}"

puts "\n💰 Inventory Value:"
finished_goods_value = Product.where(product_type: 'finished_good').sum { |p| p.cost_price * p.current_stock }
raw_materials_value = Product.where(product_type: 'raw_material').sum { |p| p.cost_price * p.current_stock }
total_inventory_value = finished_goods_value + raw_materials_value

puts "  • Finished Goods Inventory: $#{finished_goods_value.round(2)}"
puts "  • Raw Materials Inventory: $#{raw_materials_value.round(2)}"
puts "  • Total Inventory Value: $#{total_inventory_value.round(2)}"

puts "\n📋 Products by Tax Rate:"
Product.where(product_type: 'finished_good').group_by(&:tax_rate).each do |tax, products|
  puts "  • #{tax.name}: #{products.count} products"
end

puts "\n" + "=" * 80
puts "💡 HOW PRODUCTS WORK IN MANUFACTURING:"
puts "=" * 80

puts "\n1️⃣  BUYING RAW MATERIALS:"
puts "   When you buy oak wood for $800:"
puts "     Debit: Inventory - Raw Materials $800"
puts "     Credit: Cash/Accounts Payable $800"

puts "\n2️⃣  MANUFACTURING PROCESS:"
puts "   When you start making a chair:"
puts "     a) Transfer raw materials to WIP:"
puts "        Debit: WIP Inventory $30"
puts "        Credit: Raw Materials Inventory $30"
puts ""
puts "     b) Add direct labor:"
puts "        Debit: WIP Inventory $20"
puts "        Credit: Wages Payable $20"
puts ""
puts "     c) When chair is finished:"
puts "        Debit: Finished Goods Inventory $60"
puts "        Credit: WIP Inventory $60"

puts "\n3️⃣  SELLING A PRODUCT:"
puts "   When you sell office chair for $100 (cost: $60):"
puts ""
puts "     a) Record the SALE (revenue):"
puts "        Debit: Cash/Accounts Receivable $110"
puts "        Credit: Sales Revenue $100"
puts "        Credit: Sales Tax Payable $10"
puts ""
puts "     b) Record the COST (expense):"
puts "        Debit: Cost of Goods Sold $60"
puts "        Credit: Finished Goods Inventory $60"
puts ""
puts "     Result:"
puts "       • Revenue: $100"
puts "       • COGS: $60"
puts "       • Gross Profit: $40"
puts "       • Tax collected: $10 (owed to government)"

puts "\n4️⃣  INVENTORY LEVELS:"
puts "   System tracks stock automatically:"
Product.where(product_type: 'finished_good', track_inventory: true).each do |product|
  status = product.current_stock <= product.minimum_stock ? "⚠️  LOW STOCK" : "✓"
  puts "     #{status} #{product.name}: #{product.current_stock} units"
  if product.current_stock <= product.minimum_stock
    puts "        → Need to manufacture #{product.reorder_quantity} more units"
  end
end

puts "\n📈 PROFITABILITY ANALYSIS:"
puts "=" * 80

Product.where(product_type: 'finished_good', active: true).each do |product|
  next if product.selling_price.zero?
  
  profit = product.selling_price - product.cost_price
  margin = (profit / product.selling_price * 100).round(1)
  
  puts "\n  #{product.name}:"
  puts "    Cost: $#{product.cost_price}"
  puts "    Selling Price: $#{product.selling_price}"
  puts "    Profit per unit: $#{profit} (#{margin}% margin)"
  puts "    Tax: #{product.tax_rate.rate}%"
  puts "    Customer pays: $#{(product.selling_price * (1 + product.tax_rate.rate/100)).round(2)}"
  
  if product.track_inventory && product.current_stock > 0
    potential_profit = profit * product.current_stock
    puts "    Current stock: #{product.current_stock} units"
    puts "    Potential profit if all sold: $#{potential_profit.round(2)}"
  end
end

puts "\n" + "=" * 80
puts "🎯 NEXT STEPS:"
puts "=" * 80
puts "  1. Review product pricing and margins"
puts "  2. Adjust tax rates if needed for your region"
puts "  3. Create customers (Step 5)"
puts "  4. Create suppliers for raw materials (Step 6)"
puts "  5. Start recording transactions:"
puts "     • Purchase raw materials"
puts "     • Record manufacturing (WIP → Finished Goods)"
puts "     • Create sales invoices"
puts "     • Track inventory levels"

puts "\n✅ Product seed file completed!"
puts "=" * 80