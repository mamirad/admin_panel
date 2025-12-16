# db/seeds/01_chart_of_accounts.rb
# ==============================================================================
# CHART OF ACCOUNTS FOR MANUFACTURING COMPANY
# ==============================================================================
# 
# ACCOUNTING BASICS FOR BEGINNERS:
# ---------------------------------
# In accounting, we have 5 types of accounts:
# 
# 1. ASSETS = Things the company OWNS (Cash, Inventory, Equipment)
#    - When assets INCREASE → DEBIT
#    - When assets DECREASE → CREDIT
# 
# 2. LIABILITIES = Things the company OWES (Loans, Bills to pay)
#    - When liabilities INCREASE → CREDIT
#    - When liabilities DECREASE → DEBIT
# 
# 3. EQUITY = Owner's stake in the company
#    - When equity INCREASES → CREDIT
#    - When equity DECREASES → DEBIT
# 
# 4. REVENUE = Money EARNED (Sales, Services)
#    - When revenue INCREASES → CREDIT
#    - When revenue DECREASES → DEBIT
# 
# 5. EXPENSES = Money SPENT (Rent, Salaries, Materials)
#    - When expenses INCREASE → DEBIT
#    - When expenses DECREASE → CREDIT
# 
# IMPORTANT: Debit = Credit (always balanced!)
# ==============================================================================

puts "🌱 Creating Chart of Accounts for Manufacturing Company..."
puts "=" * 80

# ==============================================================================
# STEP 1: CREATE ASSET ACCOUNTS
# ==============================================================================
# Assets are things your company OWNS
# These accounts have DEBIT balances (more debit = more assets)

puts "\n💰 STEP 1: Creating ASSET Accounts..."
puts "-" * 80

# -----------------------------------------------------------------------------
# CURRENT ASSETS (Assets that will be used/sold within 1 year)
# -----------------------------------------------------------------------------

# 💵 CASH ACCOUNTS
# Why we need: To track physical cash and money in bank
puts "\n  📌 Cash & Bank Accounts:"

cash = Plutus::Asset.create!(
  name: 'Cash on Hand'
  # Comment: Physical cash in office/register
  # Debit: When we receive cash
  # Credit: When we pay with cash
)
puts "    ✓ Cash on Hand"

bank_checking = Plutus::Asset.create!(
  name: 'Bank - Checking Account'
  # Comment: Main business bank account
  # Debit: When we deposit money
  # Credit: When we write checks or transfer money out
)
puts "    ✓ Bank - Checking Account"

bank_savings = Plutus::Asset.create!(
  name: 'Bank - Savings Account'
  # Comment: Savings/reserve account
  # Debit: When we save money
  # Credit: When we withdraw from savings
)
puts "    ✓ Bank - Savings Account"

# 👥 ACCOUNTS RECEIVABLE
# Why we need: To track money CUSTOMERS OWE US (they bought on credit)
puts "\n  📌 Receivables:"

accounts_receivable = Plutus::Asset.create!(
  name: 'Accounts Receivable'
  # Comment: Money customers owe us from credit sales
  # Debit: When customer buys on credit (they owe us)
  # Credit: When customer pays us
  # Example: Sold $1,000 on credit
  #   Debit: Accounts Receivable $1,000
  #   Credit: Sales Revenue $1,000
)
puts "    ✓ Accounts Receivable"

# 📦 INVENTORY ACCOUNTS (Very Important for Manufacturing!)
# Why we need: To track raw materials, work in progress, and finished goods
puts "\n  📌 Inventory Accounts (MANUFACTURING SPECIFIC):"

raw_materials = Plutus::Asset.create!(
  name: 'Inventory - Raw Materials'
  # Comment: Materials we bought but haven't used yet (wood, steel, plastic, etc.)
  # Debit: When we BUY raw materials
  # Credit: When we USE materials in production
  # Example: Bought $5,000 of steel
  #   Debit: Inventory - Raw Materials $5,000
  #   Credit: Cash/Accounts Payable $5,000
)
puts "    ✓ Inventory - Raw Materials"

work_in_progress = Plutus::Asset.create!(
  name: 'Inventory - Work in Progress (WIP)'
  # Comment: Products we're currently making (not finished yet)
  # Debit: When we start making something (transfer from raw materials + add labor)
  # Credit: When product is finished (transfer to finished goods)
  # Example: Started making chairs, used $500 materials + $200 labor
  #   Debit: WIP $700
  #   Credit: Raw Materials $500
  #   Credit: Wages Payable $200
)
puts "    ✓ Inventory - Work in Progress (WIP)"

finished_goods = Plutus::Asset.create!(
  name: 'Inventory - Finished Goods'
  # Comment: Completed products ready to sell
  # Debit: When we finish making products (transfer from WIP)
  # Credit: When we SELL products (transfer to Cost of Goods Sold)
  # Example: Finished chairs worth $1,000
  #   Debit: Finished Goods $1,000
  #   Credit: WIP $1,000
  # When sold:
  #   Debit: Cost of Goods Sold $1,000
  #   Credit: Finished Goods $1,000
)
puts "    ✓ Inventory - Finished Goods"

# 🏭 MANUFACTURING SUPPLIES
# Why we need: Small items used in factory (not part of product)
manufacturing_supplies = Plutus::Asset.create!(
  name: 'Manufacturing Supplies'
  # Comment: Factory supplies (oil, cleaning materials, small tools)
  # These are NOT part of the product, just help in making it
  # Debit: When we buy supplies
  # Credit: When we use supplies (becomes expense)
)
puts "    ✓ Manufacturing Supplies"

# -----------------------------------------------------------------------------
# FIXED ASSETS (Assets that last MORE than 1 year)
# -----------------------------------------------------------------------------
puts "\n  📌 Fixed Assets (Long-term):"

# 🏭 MANUFACTURING EQUIPMENT
manufacturing_equipment = Plutus::Asset.create!(
  name: 'Manufacturing Equipment'
  # Comment: Machines used to make products (lathes, presses, etc.)
  # Debit: When we BUY equipment
  # Credit: Never directly - use accumulated depreciation instead
  # Example: Bought machine for $50,000
  #   Debit: Manufacturing Equipment $50,000
  #   Credit: Cash $50,000
)
puts "    ✓ Manufacturing Equipment"

# 🏢 BUILDING
building = Plutus::Asset.create!(
  name: 'Building - Factory'
  # Comment: Factory building we own
  # Debit: When we buy building
  # Credit: Never directly - use accumulated depreciation
)
puts "    ✓ Building - Factory"

# 🚛 VEHICLES
vehicles = Plutus::Asset.create!(
  name: 'Vehicles'
  # Comment: Delivery trucks, forklifts, etc.
  # Debit: When we buy vehicles
)
puts "    ✓ Vehicles"

# 💻 OFFICE EQUIPMENT
office_equipment = Plutus::Asset.create!(
  name: 'Office Equipment'
  # Comment: Computers, printers, furniture for office (not factory)
  # Debit: When we buy office equipment
)
puts "    ✓ Office Equipment"

# 📉 ACCUMULATED DEPRECIATION (This is a CONTRA ASSET - reduces assets)
# Why we need: Equipment gets OLD and loses value over time
accumulated_depreciation_equipment = Plutus::Asset.create!(
  name: 'Accumulated Depreciation - Equipment',
  contra: true
  # Comment: Tracks how much value equipment has LOST over time
  # This is CONTRA ASSET (opposite of normal asset)
  # Debit: Never (only when we sell/dispose equipment)
  # Credit: Each month/year as equipment gets older
  # Example: Machine cost $50,000, loses $5,000 value per year
  #   Debit: Depreciation Expense $5,000
  #   Credit: Accumulated Depreciation $5,000
  # Net value = Equipment - Accumulated Depreciation
)
puts "    ✓ Accumulated Depreciation - Equipment (Contra Asset)"

accumulated_depreciation_building = Plutus::Asset.create!(
  name: 'Accumulated Depreciation - Building',
  contra: true
  # Comment: Building loses value over time too
)
puts "    ✓ Accumulated Depreciation - Building (Contra Asset)"

accumulated_depreciation_vehicles = Plutus::Asset.create!(
  name: 'Accumulated Depreciation - Vehicles',
  contra: true
  # Comment: Vehicles lose value (wear and tear)
)
puts "    ✓ Accumulated Depreciation - Vehicles (Contra Asset)"

puts "\n  ✅ Total Asset Accounts Created: #{Plutus::Asset.count}"

# ==============================================================================
# STEP 2: CREATE LIABILITY ACCOUNTS
# ==============================================================================
# Liabilities are things your company OWES to others
# These accounts have CREDIT balances (more credit = more owed)

puts "\n💳 STEP 2: Creating LIABILITY Accounts..."
puts "-" * 80

# -----------------------------------------------------------------------------
# CURRENT LIABILITIES (Debts to pay within 1 year)
# -----------------------------------------------------------------------------

# 🏪 ACCOUNTS PAYABLE
# Why we need: To track money WE OWE TO SUPPLIERS (we bought on credit)
puts "\n  📌 Payables:"

accounts_payable = Plutus::Liability.create!(
  name: 'Accounts Payable'
  # Comment: Money we owe to suppliers for materials/services bought on credit
  # Debit: When we PAY suppliers
  # Credit: When we BUY on credit (we owe money)
  # Example: Bought $2,000 materials on credit from supplier
  #   Debit: Raw Materials Inventory $2,000
  #   Credit: Accounts Payable $2,000
  # When we pay:
  #   Debit: Accounts Payable $2,000
  #   Credit: Cash $2,000
)
puts "    ✓ Accounts Payable"

# 💰 WAGES PAYABLE
# Why we need: To track salary/wages we owe to workers but haven't paid yet
puts "\n  📌 Employee-Related:"

wages_payable = Plutus::Liability.create!(
  name: 'Wages Payable'
  # Comment: Salary/wages earned by employees but not yet paid
  # Debit: When we PAY employees
  # Credit: When employees WORK (we owe them)
  # Example: Workers earned $10,000 this month (not paid yet)
  #   Debit: Wage Expense $10,000
  #   Credit: Wages Payable $10,000
  # On payday:
  #   Debit: Wages Payable $10,000
  #   Credit: Cash $10,000
)
puts "    ✓ Wages Payable"

# 🏛️ TAXES PAYABLE
# Why we need: To track taxes we owe to government
puts "\n  📌 Tax-Related:"

sales_tax_payable = Plutus::Liability.create!(
  name: 'Sales Tax Payable'
  # Comment: Sales tax collected from customers (we must pay to government)
  # Debit: When we PAY government
  # Credit: When we COLLECT tax from customers
  # Example: Sold product for $100 + $10 tax
  #   Debit: Cash $110
  #   Credit: Sales Revenue $100
  #   Credit: Sales Tax Payable $10
  # When we pay government:
  #   Debit: Sales Tax Payable $10
  #   Credit: Cash $10
)
puts "    ✓ Sales Tax Payable"

income_tax_payable = Plutus::Liability.create!(
  name: 'Income Tax Payable'
  # Comment: Company income tax we owe to government
  # Credit: When we calculate tax owed
  # Debit: When we pay government
)
puts "    ✓ Income Tax Payable"

# -----------------------------------------------------------------------------
# LONG-TERM LIABILITIES (Debts to pay after 1 year)
# -----------------------------------------------------------------------------
puts "\n  📌 Long-term Debts:"

# 🏦 LOANS
loan_payable = Plutus::Liability.create!(
  name: 'Loan Payable - Bank'
  # Comment: Long-term bank loan for equipment/building
  # Debit: When we PAY BACK loan
  # Credit: When we GET loan
  # Example: Borrowed $100,000 to buy equipment
  #   Debit: Cash $100,000
  #   Credit: Loan Payable $100,000
  # When we pay monthly:
  #   Debit: Loan Payable $1,000
  #   Debit: Interest Expense $200
  #   Credit: Cash $1,200
)
puts "    ✓ Loan Payable - Bank"

puts "\n  ✅ Total Liability Accounts Created: #{Plutus::Liability.count}"

# ==============================================================================
# STEP 3: CREATE EQUITY ACCOUNTS
# ==============================================================================
# Equity = Owner's stake in the company
# These accounts have CREDIT balances

puts "\n🏆 STEP 3: Creating EQUITY Accounts..."
puts "-" * 80

owners_equity = Plutus::Equity.create!(
  name: "Owner's Capital"
  # Comment: Money owner invested in the business
  # Debit: When owner withdraws money
  # Credit: When owner invests money
  # Example: Owner invested $50,000 to start business
  #   Debit: Cash $50,000
  #   Credit: Owner's Capital $50,000
)
puts "  ✓ Owner's Capital"

retained_earnings = Plutus::Equity.create!(
  name: 'Retained Earnings'
  # Comment: Accumulated profits kept in business (not withdrawn)
  # Credit: When we have profits at year-end
  # Debit: When we have losses
  # This increases automatically when Revenue > Expenses
)
puts "  ✓ Retained Earnings"

owners_drawings = Plutus::Equity.create!(
  name: "Owner's Drawings",
  contra: true
  # Comment: Money owner takes out for personal use (reduces equity)
  # This is CONTRA EQUITY (opposite of normal equity)
  # Debit: When owner withdraws money
  # Credit: Never normally
  # Example: Owner withdrew $5,000 for personal use
  #   Debit: Owner's Drawings $5,000
  #   Credit: Cash $5,000
)
puts "  ✓ Owner's Drawings (Contra Equity)"

puts "\n  ✅ Total Equity Accounts Created: #{Plutus::Equity.count}"

# ==============================================================================
# STEP 4: CREATE REVENUE ACCOUNTS
# ==============================================================================
# Revenue = Money EARNED from business activities
# These accounts have CREDIT balances (more credit = more revenue)

puts "\n💵 STEP 4: Creating REVENUE Accounts..."
puts "-" * 80

# 🏭 MANUFACTURING SALES
sales_finished_goods = Plutus::Revenue.create!(
  name: 'Sales - Finished Goods'
  # Comment: Revenue from selling our manufactured products
  # Debit: Never normally (only for returns/discounts)
  # Credit: When we SELL products
  # Example: Sold 10 chairs for $100 each = $1,000
  #   Debit: Cash (or Accounts Receivable) $1,000
  #   Credit: Sales - Finished Goods $1,000
  # IMPORTANT: This is REVENUE, not profit!
  # Profit = Revenue - Cost of Goods Sold - Expenses
)
puts "  ✓ Sales - Finished Goods"

# 📦 OTHER REVENUE
scrap_sales = Plutus::Revenue.create!(
  name: 'Scrap Sales Revenue'
  # Comment: Money from selling scrap materials/waste from manufacturing
  # Credit: When we sell scrap metal, waste materials, etc.
  # Example: Sold scrap metal for $500
  #   Debit: Cash $500
  #   Credit: Scrap Sales Revenue $500
)
puts "  ✓ Scrap Sales Revenue"

# 💰 OTHER INCOME
interest_income = Plutus::Revenue.create!(
  name: 'Interest Income'
  # Comment: Interest earned on bank savings
  # Credit: When bank pays interest
)
puts "  ✓ Interest Income"

# ↩️ CONTRA REVENUE (reduces revenue)
sales_returns = Plutus::Revenue.create!(
  name: 'Sales Returns & Allowances',
  contra: true
  # Comment: When customers return products or get discounts
  # This is CONTRA REVENUE (reduces total revenue)
  # Debit: When customers return products
  # Credit: Never normally
  # Example: Customer returned defective chair worth $100
  #   Debit: Sales Returns $100
  #   Credit: Cash (or Accounts Receivable) $100
)
puts "  ✓ Sales Returns & Allowances (Contra Revenue)"

puts "\n  ✅ Total Revenue Accounts Created: #{Plutus::Revenue.count}"

# ==============================================================================
# STEP 5: CREATE EXPENSE ACCOUNTS  
# ==============================================================================
# Expenses = Money SPENT to run the business
# These accounts have DEBIT balances (more debit = more expenses)

puts "\n💸 STEP 5: Creating EXPENSE Accounts..."
puts "-" * 80

# -----------------------------------------------------------------------------
# COST OF GOODS SOLD (Direct costs to make products)
# -----------------------------------------------------------------------------
puts "\n  📌 Cost of Goods Sold (COGS) - Manufacturing:"

cogs = Plutus::Expense.create!(
  name: 'Cost of Goods Sold'
  # Comment: The COST of products we sold (not the selling price!)
  # Debit: When we SELL products (transfer cost from inventory)
  # Credit: Never normally
  # Example: Sold chairs that COST us $600 to make (sold for $1,000)
  #   At time of sale:
  #   Debit: Cost of Goods Sold $600
  #   Credit: Finished Goods Inventory $600
  # 
  # Profit calculation:
  #   Sales Revenue: $1,000 (what customer paid)
  #   COGS: $600 (what it cost us to make)
  #   Gross Profit: $400
)
puts "    ✓ Cost of Goods Sold"

# -----------------------------------------------------------------------------
# MANUFACTURING EXPENSES (Factory expenses)
# -----------------------------------------------------------------------------
puts "\n  📌 Manufacturing Overhead (Factory expenses):"

direct_labor = Plutus::Expense.create!(
  name: 'Direct Labor'
  # Comment: Wages of workers who DIRECTLY make products (assembly line workers)
  # Debit: When we pay factory workers
  # Example: Paid assembly workers $8,000
  #   Debit: Direct Labor $8,000
  #   Credit: Cash $8,000
)
puts "    ✓ Direct Labor"

factory_utilities = Plutus::Expense.create!(
  name: 'Factory Utilities'
  # Comment: Electricity, water, gas for the FACTORY (not office)
  # Debit: When we pay utility bills for factory
)
puts "    ✓ Factory Utilities"

factory_rent = Plutus::Expense.create!(
  name: 'Factory Rent'
  # Comment: Rent for factory building (if we don't own it)
  # Debit: When we pay factory rent
)
puts "    ✓ Factory Rent"

factory_supplies_expense = Plutus::Expense.create!(
  name: 'Factory Supplies Expense'
  # Comment: When we USE manufacturing supplies (oil, cleaners, etc.)
  # Debit: When supplies are used
  # Example: Used $500 of supplies
  #   Debit: Factory Supplies Expense $500
  #   Credit: Manufacturing Supplies (asset) $500
)
puts "    ✓ Factory Supplies Expense"

equipment_maintenance = Plutus::Expense.create!(
  name: 'Equipment Maintenance & Repairs'
  # Comment: Fixing and maintaining factory machines
  # Debit: When we pay for repairs
)
puts "    ✓ Equipment Maintenance & Repairs"

depreciation_expense = Plutus::Expense.create!(
  name: 'Depreciation Expense - Manufacturing'
  # Comment: Allocating equipment cost over its useful life
  # Debit: Each month/year as equipment gets older
  # Credit: Goes to Accumulated Depreciation (contra asset)
  # Example: Machine cost $60,000, useful life 10 years
  #   Annual depreciation = $6,000
  #   Monthly entry:
  #   Debit: Depreciation Expense $500
  #   Credit: Accumulated Depreciation - Equipment $500
)
puts "    ✓ Depreciation Expense - Manufacturing"

# -----------------------------------------------------------------------------
# OPERATING EXPENSES (Running the business - not making products)
# -----------------------------------------------------------------------------
puts "\n  📌 Operating Expenses (Office & Sales):"

# Office expenses
office_salaries = Plutus::Expense.create!(
  name: 'Office Salaries'
  # Comment: Salaries of office staff (manager, accountant, secretary)
  # NOT factory workers - those are "Direct Labor"
  # Debit: When we pay office staff
)
puts "    ✓ Office Salaries"

office_rent = Plutus::Expense.create!(
  name: 'Office Rent'
  # Comment: Rent for office space (separate from factory)
  # Debit: When we pay office rent
)
puts "    ✓ Office Rent"

office_utilities = Plutus::Expense.create!(
  name: 'Office Utilities'
  # Comment: Electricity, internet for OFFICE (not factory)
  # Debit: When we pay office utility bills
)
puts "    ✓ Office Utilities"

office_supplies = Plutus::Expense.create!(
  name: 'Office Supplies'
  # Comment: Pens, paper, printer ink for office
  # Debit: When we buy office supplies
)
puts "    ✓ Office Supplies"

# Sales & Marketing
advertising_expense = Plutus::Expense.create!(
  name: 'Advertising Expense'
  # Comment: Marketing, ads, promotions to sell products
  # Debit: When we pay for advertising
)
puts "    ✓ Advertising Expense"

sales_commissions = Plutus::Expense.create!(
  name: 'Sales Commissions'
  # Comment: Commission paid to salespeople
  # Debit: When we pay sales commissions
)
puts "    ✓ Sales Commissions"

delivery_expense = Plutus::Expense.create!(
  name: 'Delivery Expense'
  # Comment: Cost to deliver products to customers
  # Debit: When we pay for shipping/delivery
)
puts "    ✓ Delivery Expense"

# Other business expenses
insurance_expense = Plutus::Expense.create!(
  name: 'Insurance Expense'
  # Comment: Business insurance (liability, property, etc.)
  # Debit: When we pay insurance premiums
)
puts "    ✓ Insurance Expense"

bank_fees = Plutus::Expense.create!(
  name: 'Bank Fees'
  # Comment: Bank charges, transaction fees
  # Debit: When bank charges fees
)
puts "    ✓ Bank Fees"

interest_expense = Plutus::Expense.create!(
  name: 'Interest Expense'
  # Comment: Interest paid on loans
  # Debit: When we pay loan interest
  # Example: Monthly loan payment $1,200 ($1,000 principal + $200 interest)
  #   Debit: Loan Payable $1,000
  #   Debit: Interest Expense $200
  #   Credit: Cash $1,200
)
puts "    ✓ Interest Expense"

puts "\n  ✅ Total Expense Accounts Created: #{Plutus::Expense.count}"

# ==============================================================================
# SUMMARY
# ==============================================================================
puts "\n" + "=" * 80
puts "✅ CHART OF ACCOUNTS CREATED SUCCESSFULLY!"
puts "=" * 80

puts "\n📊 Summary for Manufacturing Company:"
puts "  • Total Accounts: #{Plutus::Account.count}"
puts "  • Assets: #{Plutus::Asset.count} (including 3 inventory accounts)"
puts "  • Liabilities: #{Plutus::Liability.count}"
puts "  • Equity: #{Plutus::Equity.count}"
puts "  • Revenue: #{Plutus::Revenue.count}"
puts "  • Expenses: #{Plutus::Expense.count}"

puts "\n🏭 MANUFACTURING-SPECIFIC ACCOUNTS:"
puts "  ✓ Raw Materials Inventory"
puts "  ✓ Work in Progress Inventory"
puts "  ✓ Finished Goods Inventory"
puts "  ✓ Direct Labor"
puts "  ✓ Manufacturing Overhead accounts"

puts "\n📚 KEY CONCEPTS FOR MANUFACTURING:"
puts "  1. When you BUY raw materials:"
puts "     Debit: Raw Materials Inventory"
puts "     Credit: Cash/Accounts Payable"
puts ""
puts "  2. When you START making a product:"
puts "     Debit: Work in Progress"
puts "     Credit: Raw Materials + Wages Payable"
puts ""
puts "  3. When you FINISH a product:"
puts "     Debit: Finished Goods"
puts "     Credit: Work in Progress"
puts ""
puts "  4. When you SELL a product:"
puts "     • Record the SALE (revenue):"
puts "       Debit: Cash/Accounts Receivable"
puts "       Credit: Sales Revenue"
puts "     • Record the COST (expense):"
puts "       Debit: Cost of Goods Sold"
puts "       Credit: Finished Goods"

puts "\n💡 Next Steps:"
puts "  1. Run this seed file: rails db:seed"
puts "  2. Next, we'll create Company Settings"
puts "  3. Then Tax Rates"
puts "  4. Then Products with proper inventory setup"
puts "=" * 80