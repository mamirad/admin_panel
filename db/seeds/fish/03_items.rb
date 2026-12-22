[
  ["Rahoo  down", "RAHOO-DOWM", :finished_good, :kg],
	["Rahoo double down", "RAHOO-DOUBLE-DOWM", :finished_good, :kg],
  ["Rahoo 1kg", "RAHOO-1KG", :finished_good, :kg],
  ["Rahoo swwa", "RAHOO-SWWA", :finished_good, :kg],
  ["Rahoo derh", "RAHOO-DERH", :finished_good, :kg],
  ["Rahoo 2kg", "RAHOO-2KG", :finished_good, :kg],
  ["Rahoo 2.5KG", "RAHOO-2.5KG", :finished_good, :kg]
].each do |name, sku, product_kind, unit_of_measure|
	Item.find_or_create_by!(sku: sku) do |item|
		item.name = name
		item.product_kind = product_kind
		item.unit_of_measure = unit_of_measure
		item.valuation_method = :fifo
		item.status = :active
	end
end
puts 'Items initialized.'