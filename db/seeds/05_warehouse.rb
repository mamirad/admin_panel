[
  { code: "SOM-WH-MIX-01",  name: "Mixed Goods Warehouse",      warehouse_type: :mix,      status: :active }
].each do |attrs|
  warehouse = Warehouse.find_or_initialize_by(code: attrs[:code])
  warehouse.assign_attributes(attrs)
  warehouse.save!
  puts "#{warehouse.persisted? ? 'Upserted' : 'Failed'}: #{warehouse.code} - #{warehouse.name}"
end