[
	["Mustard Seed", "SEED-MUSTARD", :raw_material, :kg],
	["canola Seed", "SEED-CANOLA", :raw_material, :kg],
	["canola Oil", "OIL-CANOLA", :finished_good, :kg],
	["canola Oil Cake", "BYPRODUCT-CANOLA-OIL-CAKE", :finished_good, :kg],
  ["Mustard Oil", "OIL-MUSTARD", :finished_good, :kg],
  ["Mustard Oil Cake", "BYPRODUCT-MUSTARD-OIL-CAKE", :finished_good, :kg],
	["Cottonseed", "SEED-COTTON", :raw_material, :kg],
	["Cottonseed Oil", "OIL-COTTON", :finished_good, :kg],
	["Cotton Oil Cake", "BYPRODUCT-COTTON-OIL-CAKE", :finished_good, :kg],
	["sesameseed", "SEED-SESAME", :raw_material, :kg],
  ["Sesameseed Oil", "OIL-SESAME", :finished_good, :kg],
	["Sesame Oil Cake", "BYPRODUCT-SESAME-OIL-CAKE", :finished_good, :kg],
	["Wanda", "BYPRODUCT-WANDA", :finished_good, :bag],
	["Chokar", "BYPRODUCT-CHOKAR", :finished_good, :bag]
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