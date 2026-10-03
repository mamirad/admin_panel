PosSetting.where(key: 'prices_include_tax').first_or_create!(value: 'false')
PosSetting.where(key: 'default_tax_rate').first_or_create!(value: '0')
PosSetting.where(key: 'max_cashier_discount_percent').first_or_create!(value: '10')
PosSetting.where(key: 'coupon_stackable_with_promotions').first_or_create!(value: 'true')
PosSetting.where(key: 'allow_coupons_offline').first_or_create!(value: 'false')
PosSetting.where(key: 'price_drift_tolerance_percent').first_or_create!(value: '0')
PosSetting.where(key: 'clock_skew_warning_minutes').first_or_create!(value: '5')
PosSetting.where(key: 'synced_sales_retention_days').first_or_create!(value: '7')
PosSetting.where(key: 'shop_name').first_or_create!(value: '')
PosSetting.where(key: 'shop_address').first_or_create!(value: '')
PosSetting.where(key: 'shop_phone').first_or_create!(value: '')
PosSetting.where(key: 'tax_registration_no').first_or_create!(value: '')

%w[Cash JazzCash Easypaisa Card].each do |name|
  Plutus::Asset.find_or_create_by!(name: name)
end

Plutus::Asset.find_or_create_by!(name: 'Accounts Receivable')
Plutus::Asset.find_or_create_by!(name: 'Inventory')
Plutus::Revenue.find_or_create_by!(name: 'Sales Revenue')
Plutus::Revenue.find_or_create_by!(name: 'Profit on Sales')
Plutus::Revenue.find_or_create_by!(name: 'Sales Discounts', contra: true)
Plutus::Liability.find_or_create_by!(name: 'Sales Tax Payable')
Plutus::Expense.find_or_create_by!(name: 'Cost of Goods Sold')
