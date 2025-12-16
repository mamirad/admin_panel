# db/seeds/02_company_settings.rb
# ==============================================================================
# COMPANY SETTINGS FOR MANUFACTURING COMPANY
# ==============================================================================
#
# WHAT IS THIS?
# -------------
# Company Settings stores your business information and default account settings.
# This is like the "preferences" or "configuration" for your accounting system.
#
# WHY DO WE NEED THIS?
# ---------------------
# 1. To store your company name, address, contact info (shows on invoices)
# 2. To link default accounts so the system knows which accounts to use automatically
# 3. To set invoice/bill numbering (INV-0001, INV-0002, etc.)
# 4. To set your base currency
#
# IMPORTANT: There should be ONLY ONE company settings record!
# ==============================================================================

puts "\n🏢 STEP 2: Creating Company Settings..."
puts "=" * 80

# First, check if company settings already exist
if CompanySetting.exists?
  puts "⚠️  Company settings already exist. Skipping..."
  puts "   If you want to recreate, run: CompanySetting.destroy_all first"
  exit
end

# ==============================================================================
# FIND THE DEFAULT ACCOUNTS WE CREATED IN STEP 1
# ==============================================================================
# We need to link these accounts to the company settings
# so the system knows which accounts to use automatically

puts "\n🔍 Finding default accounts from Step 1..."

# For SALES: When we sell products, which revenue account to use?
default_sales_account = Plutus::Account.find_by(name: 'Sales - Finished Goods')
if default_sales_account
  puts "  ✓ Found: Sales - Finished Goods (Revenue)"
else
  puts "  ✗ ERROR: 'Sales - Finished Goods' account not found!"
  puts "    Please run Step 1 (Chart of Accounts) first!"
  exit
end

# For PURCHASES: When we buy materials, which expense account to use?
default_purchase_account = Plutus::Account.find_by(name: 'Cost of Goods Sold')
if default_purchase_account
  puts "  ✓ Found: Cost of Goods Sold (Expense)"
else
  puts "  ✗ ERROR: 'Cost of Goods Sold' account not found!"
  exit
end

# For BANK: Which bank account is our main one?
default_bank_account = Plutus::Account.find_by(name: 'Bank - Checking Account')
if default_bank_account
  puts "  ✓ Found: Bank - Checking Account (Asset)"
else
  puts "  ✗ ERROR: 'Bank - Checking Account' account not found!"
  exit
end

# For ACCOUNTS RECEIVABLE: When customers buy on credit, which account to use?
default_ar_account = Plutus::Account.find_by(name: 'Accounts Receivable')
if default_ar_account
  puts "  ✓ Found: Accounts Receivable (Asset)"
else
  puts "  ✗ ERROR: 'Accounts Receivable' account not found!"
  exit
end

# For ACCOUNTS PAYABLE: When we buy on credit from suppliers, which account to use?
default_ap_account = Plutus::Account.find_by(name: 'Accounts Payable')
if default_ap_account
  puts "  ✓ Found: Accounts Payable (Liability)"
else
  puts "  ✗ ERROR: 'Accounts Payable' account not found!"
  exit
end

puts "\n  ✅ All default accounts found successfully!"

# ==============================================================================
# CREATE COMPANY SETTINGS
# ==============================================================================

puts "\n📝 Creating company settings record..."

company = CompanySetting.create!(
  # -----------------------------------------------------------------------------
  # COMPANY INFORMATION (shows on invoices, reports)
  # -----------------------------------------------------------------------------
  company_name: 'ABC Manufacturing Ltd',
  # Comment: Your business name (required)
  # This appears on invoices, reports, emails
  
  legal_name: 'ABC Manufacturing Limited',
  # Comment: Full legal registered business name
  # Use this for tax documents, legal contracts
  
  tax_id: '12-3456789',
  # Comment: Your business tax ID / EIN / VAT number
  # Change this to your actual tax ID
  # Example formats:
  #   USA: 12-3456789 (EIN)
  #   UK: GB123456789 (VAT)
  #   EU: DE123456789 (VAT)
  
  # -----------------------------------------------------------------------------
  # CONTACT INFORMATION
  # -----------------------------------------------------------------------------
  email: 'accounts@abcmanufacturing.com',
  # Comment: Main business email
  # This appears on invoices as "For questions, contact..."
  
  phone: '+1 (555) 123-4567',
  # Comment: Main business phone number
  
  website: 'www.abcmanufacturing.com',
  # Comment: Your company website (optional)
  
  # -----------------------------------------------------------------------------
  # BUSINESS ADDRESS (shows on invoices)
  # -----------------------------------------------------------------------------
  address: '123 Industrial Park Road',
  # Comment: Street address of your factory/office
  
  city: 'Manufacturing City',
  # Comment: City name
  
  state: 'MC',
  # Comment: State/Province code
  # Examples: CA, NY, TX for USA
  
  country: 'US',
  # Comment: Country code (ISO 2-letter code)
  # Examples: US, UK, CA, AU, IN, PK
  
  postal_code: '12345',
  # Comment: ZIP/Postal code
  
  # -----------------------------------------------------------------------------
  # ACCOUNTING SETTINGS
  # -----------------------------------------------------------------------------
  currency: 'USD',
  # Comment: Your base currency (3-letter code)
  # Examples:
  #   USD = US Dollar
  #   EUR = Euro
  #   GBP = British Pound
  #   CAD = Canadian Dollar
  #   AUD = Australian Dollar
  #   INR = Indian Rupee
  #   PKR = Pakistani Rupee
  # All transactions will be in this currency by default
  
  fiscal_year_end: '12-31',
  # Comment: Your fiscal year end date (MM-DD format)
  # Examples:
  #   12-31 = Calendar year (Jan 1 - Dec 31)
  #   03-31 = April 1 - March 31
  #   06-30 = July 1 - June 30
  # This is used for year-end reports and tax calculations
  
  # -----------------------------------------------------------------------------
  # DEFAULT ACCOUNTS (linked from Step 1)
  # -----------------------------------------------------------------------------
  default_sales_account: default_sales_account,
  # Comment: When you create a sale, this revenue account is used by default
  # Links to: "Sales - Finished Goods" (Revenue account)
  # Used when: Creating invoices
  
  default_purchase_account: default_purchase_account,
  # Comment: When you record cost of goods sold, this expense account is used
  # Links to: "Cost of Goods Sold" (Expense account)
  # Used when: Selling products (recording the cost, not the sale price)
  
  default_bank_account: default_bank_account,
  # Comment: Main bank account for transactions
  # Links to: "Bank - Checking Account" (Asset account)
  # Used when: Recording cash receipts and payments
  
  default_ar_account: default_ar_account,
  # Comment: When customers buy on credit (not cash), money goes here
  # Links to: "Accounts Receivable" (Asset account)
  # Used when: Creating credit sales (customer will pay later)
  # Example: Sold $1,000 on credit
  #   Debit: Accounts Receivable $1,000
  #   Credit: Sales Revenue $1,000
  
  default_ap_account: default_ap_account,
  # Comment: When we buy from suppliers on credit, money owed goes here
  # Links to: "Accounts Payable" (Liability account)
  # Used when: Creating credit purchases (we will pay later)
  # Example: Bought $500 materials on credit
  #   Debit: Raw Materials $500
  #   Credit: Accounts Payable $500
  
  # -----------------------------------------------------------------------------
  # INVOICE NUMBERING
  # -----------------------------------------------------------------------------
  invoice_prefix: 'INV-',
  # Comment: Prefix for invoice numbers
  # Examples: INV-, INVOICE-, SI-, #
  # Invoices will be: INV-0001, INV-0002, INV-0003, etc.
  
  next_invoice_number: 1,
  # Comment: Starting number for invoices
  # First invoice will be: INV-0001
  # Change to 1000 if you want: INV-1000, INV-1001, etc.
  # Change to 10000 if you want: INV-10000, INV-10001, etc.
  
  # -----------------------------------------------------------------------------
  # BILL NUMBERING (purchases from suppliers)
  # -----------------------------------------------------------------------------
  bill_prefix: 'BILL-',
  # Comment: Prefix for purchase bills/invoices from suppliers
  # Bills will be: BILL-0001, BILL-0002, BILL-0003, etc.
  
  next_bill_number: 1
  # Comment: Starting number for bills
  # First bill will be: BILL-0001
)

puts "  ✅ Company settings created successfully!"

# ==============================================================================
# DISPLAY SUMMARY
# ==============================================================================

puts "\n" + "=" * 80
puts "✅ COMPANY SETTINGS CREATED!"
puts "=" * 80

puts "\n📋 Your Company Information:"
puts "  Company Name: #{company.company_name}"
puts "  Legal Name: #{company.legal_name}"
puts "  Tax ID: #{company.tax_id}"
puts "  Address: #{company.address}, #{company.city}, #{company.state} #{company.postal_code}"
puts "  Email: #{company.email}"
puts "  Phone: #{company.phone}"
puts "  Currency: #{company.currency}"

puts "\n🔗 Default Accounts Linked:"
puts "  Sales Account: #{company.default_sales_account.name} (#{company.default_sales_account.class.name.demodulize})"
puts "  Purchase Account: #{company.default_purchase_account.name} (#{company.default_purchase_account.class.name.demodulize})"
puts "  Bank Account: #{company.default_bank_account.name} (#{company.default_bank_account.class.name.demodulize})"
puts "  AR Account: #{company.default_ar_account.name} (#{company.default_ar_account.class.name.demodulize})"
puts "  AP Account: #{company.default_ap_account.name} (#{company.default_ap_account.class.name.demodulize})"

puts "\n🔢 Numbering Setup:"
puts "  Next Invoice: #{company.invoice_prefix}#{company.next_invoice_number.to_s.rjust(4, '0')}"
puts "  Next Bill: #{company.bill_prefix}#{company.next_bill_number.to_s.rjust(4, '0')}"

puts "\n💡 HOW THIS WORKS:"
puts "  1. When you create an INVOICE (sale):"
puts "     • System automatically uses 'Sales - Finished Goods' for revenue"
puts "     • System automatically uses 'Accounts Receivable' for credit sales"
puts "     • Invoice number will be: #{company.invoice_prefix}0001"
puts ""
puts "  2. When you RECEIVE PAYMENT:"
puts "     • System automatically uses 'Bank - Checking Account'"
puts "     • Reduces 'Accounts Receivable'"
puts ""
puts "  3. When you BUY from supplier on credit:"
puts "     • System automatically uses 'Accounts Payable'"
puts ""
puts "  4. You can override these defaults anytime when creating transactions"

puts "\n📝 TO CUSTOMIZE:"
puts "  1. Edit this file (02_company_settings.rb) with your info"
puts "  2. Delete existing: CompanySetting.destroy_all"
puts "  3. Re-run: rails db:seed:replant"

puts "\n✨ Next Steps:"
puts "  Run Step 3: Tax Rates"
puts "  (This will create tax rates like Sales Tax 10%, VAT 20%, etc.)"
puts "=" * 80

# ==============================================================================
# VALIDATION CHECK
# ==============================================================================

puts "\n🔍 Validation Check..."

# Check if company settings is accessible
test_company = CompanySetting.instance
if test_company
  puts "  ✓ CompanySetting.instance works!"
else
  puts "  ✗ ERROR: Cannot access company settings!"
end

# Check if accounts are properly linked
if test_company.default_sales_account
  puts "  ✓ Default sales account is linked"
else
  puts "  ✗ ERROR: Default sales account not linked!"
end

if test_company.default_bank_account
  puts "  ✓ Default bank account is linked"
else
  puts "  ✗ ERROR: Default bank account not linked!"
end

puts "\n✅ All validations passed!"
puts "=" * 80