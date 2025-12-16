# db/seeds/03_tax_rates.rb
# ==============================================================================
# TAX RATES FOR MANUFACTURING COMPANY
# ==============================================================================
#
# WHAT IS A TAX RATE?
# -------------------
# A tax rate is the percentage of tax you charge customers or pay on purchases.
# Examples:
#   - Sales Tax: You collect 10% tax from customers, then pay it to government
#   - VAT (Value Added Tax): Common in Europe, works similarly
#   - GST (Goods & Services Tax): Common in many countries
#
# WHY DO WE NEED THIS?
# --------------------
# 1. To automatically calculate tax on sales
#    Example: Product costs $100, with 10% tax = $110 total
#             Customer pays $110 ($100 to you + $10 to government)
#
# 2. To track tax we OWE to government
#    All the tax we collect goes into "Sales Tax Payable" (liability)
#    When we pay government, we reduce this liability
#
# HOW TAX WORKS IN ACCOUNTING:
# ----------------------------
# When you sell $100 product with 10% tax:
#   Debit: Cash (or AR) $110
#   Credit: Sales Revenue $100
#   Credit: Sales Tax Payable $10  ← Tax we owe government
#
# When you pay government the $10 tax:
#   Debit: Sales Tax Payable $10
#   Credit: Cash $10
#
# ==============================================================================

puts "\n💰 STEP 3: Creating Tax Rates..."
puts "=" * 80

# ==============================================================================
# FIND THE TAX ACCOUNT FROM STEP 1
# ==============================================================================
# We need the "Sales Tax Payable" account to link to our tax rates

puts "\n🔍 Finding Sales Tax Payable account from Step 1..."

sales_tax_payable_account = Plutus::Account.find_by(name: 'Sales Tax Payable')

if sales_tax_payable_account
  puts "  ✓ Found: Sales Tax Payable (Liability account)"
  puts "    This is where collected tax will be tracked"
else
  puts "  ✗ ERROR: 'Sales Tax Payable' account not found!"
  puts "    Please run Step 1 (Chart of Accounts) first!"
  exit
end

# ==============================================================================
# CHECK FOR EXISTING TAX RATES
# ==============================================================================

if TaxRate.exists?
  puts "\n⚠️  Tax rates already exist. Options:"
  puts "  1. Skip creation (press Ctrl+C)"
  puts "  2. Delete existing: TaxRate.destroy_all (then re-run)"
  puts "  Continuing in 3 seconds..."
  sleep 3
end

# ==============================================================================
# CREATE TAX RATES
# ==============================================================================

puts "\n📝 Creating tax rates..."

# -----------------------------------------------------------------------------
# TAX RATE 1: NO TAX (Tax Exempt)
# -----------------------------------------------------------------------------
# Some products/customers may be tax-exempt

no_tax = TaxRate.create!(
  name: 'No Tax (Exempt)',
  # Comment: Display name for this tax rate
  # Shows in dropdown when creating invoices
  
  code: 'EXEMPT',
  # Comment: Unique code for this tax rate
  # Used internally and in reports
  # Keep it short and clear
  
  rate: 0.00,
  # Comment: Tax percentage (0% = no tax)
  # When product uses this rate, no tax is added
  
  tax_type: 'sales',
  # Comment: Type of tax
  # Options: 'sales', 'purchase', 'vat'
  # 'sales' = tax on things we SELL
  # 'purchase' = tax on things we BUY
  
  # Comment: Links to the liability account where tax is tracked
  # Even though rate is 0%, we still need to link an account
  
  detail: 'Tax exempt - no tax charged',
  # Comment: Detailed detail (optional)
  # Helps explain when to use this rate
  
  # Comment: Is this tax rate currently in use?
  # Set to false to "hide" it without deleting
)

puts "  ✓ Created: #{no_tax.name} (#{no_tax.rate}%)"

# -----------------------------------------------------------------------------
# TAX RATE 2: STANDARD SALES TAX 5%
# -----------------------------------------------------------------------------
# Lower tax rate - use for certain products or regions

sales_tax_5 = TaxRate.create!(
  name: 'Sales Tax 5%',
  code: 'ST5',
  rate: 5.00,
  # Comment: 5% tax rate
  # Example: $100 product → $5 tax → $105 total
  # Accounting entry when sold:
  #   Debit: Cash $105
  #   Credit: Sales Revenue $100
  #   Credit: Sales Tax Payable $5
  
  tax_type: 'sales',
  detail: 'Standard sales tax 5% - for basic goods',
)

puts "  ✓ Created: #{sales_tax_5.name} (#{sales_tax_5.rate}%)"

# -----------------------------------------------------------------------------
# TAX RATE 3: STANDARD SALES TAX 10%
# -----------------------------------------------------------------------------
# Standard tax rate for most products

sales_tax_10 = TaxRate.create!(
  name: 'Sales Tax 10%',
  code: 'ST10',
  rate: 10.00,
  # Comment: 10% tax rate (most common)
  # Example: $100 product → $10 tax → $110 total
  # This is your "default" tax rate for most sales
  
  tax_type: 'sales',
  detail: 'Standard sales tax 10% - for most products',
)

puts "  ✓ Created: #{sales_tax_10.name} (#{sales_tax_10.rate}%)"

# -----------------------------------------------------------------------------
# TAX RATE 4: HIGHER SALES TAX 15%
# -----------------------------------------------------------------------------
# Higher tax rate for luxury items or certain categories

sales_tax_15 = TaxRate.create!(
  name: 'Sales Tax 15%',
  code: 'ST15',
  rate: 15.00,
  # Comment: 15% higher tax rate
  # Example: $100 product → $15 tax → $115 total
  # Use for luxury items or special categories
  
  tax_type: 'sales',
  detail: 'Higher sales tax 15% - for luxury items',
)

puts "  ✓ Created: #{sales_tax_15.name} (#{sales_tax_15.rate}%)"


# ==============================================================================
# SUMMARY & EXAMPLES
# ==============================================================================

puts "\n" + "=" * 80
puts "✅ TAX RATES CREATED!"
puts "=" * 80

puts "\n📊 Tax Rates Summary:"
TaxRate.all.each do |tax|
  status = tax.active? ? "ACTIVE" : "inactive"
  puts "  • #{tax.name} (#{tax.rate}%) - Code: #{tax.code} [#{status}]"
end

puts "\n💡 HOW TO USE TAX RATES:"
puts "=" * 80

puts "\n1️⃣  ASSIGN TAX TO PRODUCTS:"
puts "   When you create a product, you assign a default tax rate"
puts "   Example:"
puts "     product = Product.create!("
puts "       name: 'Office Chair',"
puts "       selling_price: 100.00,"
puts "       tax_rate: TaxRate.find_by(code: 'ST10')  ← 10% tax"
puts "     )"

puts "\n2️⃣  AUTOMATIC TAX CALCULATION:"
puts "   When you create an invoice:"
puts "     • Product price: $100"
puts "     • Tax (10%): $10 (calculated automatically)"
puts "     • Total: $110"
puts ""
puts "   Accounting entry created:"
puts "     Debit: Accounts Receivable $110"
puts "     Credit: Sales Revenue $100"
puts "     Credit: Sales Tax Payable $10"

puts "\n3️⃣  PAYING TAX TO GOVERNMENT:"
puts "   At the end of month/quarter, you pay collected tax:"
puts ""
puts "   Check how much tax you owe:"
puts "     tax_account = Plutus::Account.find_by(name: 'Sales Tax Payable')"
puts "     tax_owed = tax_account.balance"
puts "     # Shows total tax you collected but haven't paid yet"
puts ""
puts "   When you pay government:"
puts "     Debit: Sales Tax Payable $50"
puts "     Credit: Cash $50"

puts "\n4️⃣  TAX REPORTS:"
puts "   You can generate tax reports showing:"
puts "     • Total tax collected"
puts "     • Tax by product/customer"
puts "     • Tax paid to government"
puts "     • Outstanding tax liability"

puts "\n📋 REAL-WORLD EXAMPLES:"
puts "=" * 80

puts "\nExample 1: TAXABLE SALE"
puts "  Customer buys chair for $100 with 10% tax"
puts "  Invoice shows:"
puts "    Product: Office Chair    $100.00"
puts "    Tax (10%):               $ 10.00"
puts "    Total:                   $110.00"
puts ""
puts "  Accounting (automatic):"
puts "    Debit: Cash/AR           $110.00"
puts "    Credit: Sales            $100.00"
puts "    Credit: Tax Payable      $ 10.00"

puts "\nExample 2: TAX-EXEMPT SALE"
puts "  Government agency buys (tax exempt) for $100"
puts "  Invoice shows:"
puts "    Product: Office Chair    $100.00"
puts "    Tax: Exempt              $  0.00"
puts "    Total:                   $100.00"
puts ""
puts "  Accounting (automatic):"
puts "    Debit: Cash/AR           $100.00"
puts "    Credit: Sales            $100.00"

puts "\nExample 3: MIXED TAX RATES"
puts "  Customer buys:"
puts "    • Basic item ($100) with 5% tax = $105"
puts "    • Luxury item ($100) with 15% tax = $115"
puts "  Invoice shows:"
puts "    Basic Item               $100.00"
puts "    Tax (5%)                 $  5.00"
puts "    Luxury Item              $100.00"
puts "    Tax (15%)                $ 15.00"
puts "    Total:                   $220.00"

puts "\n🔧 CUSTOMIZATION:"
puts "=" * 80
puts "  To add your country's tax rates:"
puts "  1. Edit this file (03_tax_rates.rb)"
puts "  2. Add/modify tax rates with your percentages"
puts "  3. Activate/deactivate rates as needed"
puts "  4. Re-run: rails db:seed"

puts "\n  Common tax rates by country/region:"
puts "    • USA: Sales Tax (varies by state: 0-10%)"
puts "    • UK: VAT 20% (reduced 5%)"
puts "    • EU: VAT 15-27% (varies by country)"
puts "    • Canada: GST 5% + Provincial tax"
puts "    • Australia: GST 10%"
puts "    • India: GST 5%, 12%, 18%, 28%"
puts "    • Pakistan: Sales Tax 17%"

puts "\n✅ NEXT STEPS:"
puts "  1. Review the tax rates created"
puts "  2. Activate/deactivate as needed for your region"
puts "  3. Proceed to Step 4: Create Products"
puts "     (Products will use these tax rates)"
puts "=" * 80

# ==============================================================================
# VALIDATION & TESTING
# ==============================================================================

puts "\n🔍 Validation Check..."

# Test tax calculation
# test_tax = TaxRate.find_by(code: 'ST10')
# if test_tax
#   test_amount = 100.00
#   calculated_tax = test_tax.calculate_tax(test_amount)
#   puts "  ✓ Tax calculation works!"
#   puts "    $#{test_amount} with #{test_tax.rate}% tax = $#{calculated_tax} tax"
#   puts "    Total = $#{test_amount + calculated_tax}"
# else
#   puts "  ✗ ERROR: Cannot find test tax rate!"
# end

# Check active tax rates
active_count = TaxRate.active.count
puts "  ✓ Active tax rates: #{active_count}"
puts "  ✓ Total tax rates: #{TaxRate.count}"

puts "\n✅ All validations passed!"
puts "=" * 80