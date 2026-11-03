[
	["Inventory", "Plutus::Asset"],
	["Cash", "Plutus::Asset"],
  ["Cash in Shop", "Plutus::Asset"],
  ["JazzCash", "Plutus::Asset"],
  ["Easypaisa", "Plutus::Asset"],
  ["Card", "Plutus::Asset"],
	["Bank Account 1", "Plutus::Asset"],
	["Bank Account 2", "Plutus::Asset"],
	["Mobile Wallet", "Plutus::Asset"],
	["Accounts Payable", "Plutus::Liability"],
	["Accounts Receivable", "Plutus::Asset"],
	["Sales Revenue", "Plutus::Revenue"],
	["Profit on Sales", "Plutus::Revenue"],
  ["Sales Discounts", "Plutus::Revenue"],
  ["Sales Tax Payable", "Plutus::Liability"],
  ["Cost of Goods Sold", "Plutus::Expense"],
	["Work In Progress", "Plutus::Asset"],
  ["Production Wastage", "Plutus::Expense"],
	["Production Cost Variance", "Plutus::Expense"],
	["Inventory Adjustment", "Plutus::Expense"],
	["Opening Balance Equity", "Plutus::Equity"]
].each do |name, type|
	Plutus::Account.find_or_create_by!(name: name, type: type)
end
puts 'Chart of accounts initialized.'