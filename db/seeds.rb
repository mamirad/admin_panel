seed_files = []

seed_files += Dir[Rails.root.join("db/seeds/#{ENV['target']}/*.rb")] if ENV['target'].present?
seed_files += Dir[Rails.root.join("db/seeds/*.rb")]
sorted_seed_files = seed_files.sort_by { |file| file.split('/').last }

sorted_seed_files.each do |file|
  puts "Seeding #{File.basename(file)}..."
  load file
end

puts "Seeding done."





# ProductionRun.find_or_create_by!(
#   inventory: Inventory.find_by(batch_number: "MUSTARD-2026-001"),
#   status: :completed,
#   production_date: Date.current - 3.days
# ) do |run|
#   run.quantity_consumed = 400
#   run.reference_no = "PR-2026-001"
# end

# InventoryTransfer.find_or_create_by!(
#   inventory: Inventory.find_by(batch_number: "MUSTARD-2026-001"),
#   source_warehouse: raw_warehouse,
#   destination_warehouse: wip_warehouse,
#   transfer_date: Date.current - 1.day
# ) do |record|
#   record.quantity = 100
#   record.status = :completed
#   record.reference_no = "TR-2026-001"
# end

# puts "Seeded inventory, production, and transfer records successfully."

# mustard_oil = Item.find_by!(sku: "OIL-MUSTARD")
# city_customer = BusinessPartner.find_by!(name: "City Wholesale Customer")

# [
#   {
#     code: "WELCOME10",
#     discount_type: "percent",
#     value: 10,
#     min_order_amount: 1_000,
#     max_discount_amount: 500,
#     usage_limit: 100,
#     active: true
#   },
#   {
#     code: "CITY500",
#     discount_type: "amount",
#     value: 500,
#     min_order_amount: 5_000,
#     per_customer_limit: 1,
#     business_partner: city_customer,
#     active: true
#   }
# ].each do |attrs|
#   code = attrs.delete(:code)
#   coupon = Coupon.find_or_initialize_by(code: code)
#   coupon.assign_attributes(attrs)
#   coupon.save!
#   puts "Upserted coupon: #{coupon.code}"
# end

# [
#   {
#     name: "Mustard Oil 10% Off",
#     promo_type: "percent_off",
#     scope: "product",
#     product: mustard_oil,
#     value: 10,
#     priority: 10,
#     stackable: false,
#     active: true
#   },
#   {
#     name: "Mustard Oil Buy 2 Get 1",
#     promo_type: "buy_x_get_y",
#     scope: "product",
#     product: mustard_oil,
#     buy_qty: 2,
#     get_qty: 1,
#     priority: 20,
#     stackable: false,
#     active: true
#   },
#   {
#     name: "Orders Above 10000 Get 500 Off",
#     promo_type: "amount_off",
#     scope: "order",
#     value: 500,
#     min_order_amount: 10_000,
#     priority: 5,
#     stackable: false,
#     active: true
#   }
# ].each do |attrs|
#   name = attrs[:name]
#   promotion = Promotion.find_or_initialize_by(name: name)
#   promotion.assign_attributes(attrs)
#   promotion.save!
#   puts "Upserted promotion: #{promotion.name}"
# end
