categories = {
  "Gents Clothing" => "Clothing products for men",
  "Ladies Clothing" => "Clothing products for women",
  "Kids Clothing" => "Clothing products for children",
  "Clothing Accessories" => "Belts, caps, ties, wallets and other accessories",
  "Uniforms" => "School and office uniforms"
}

categories.each do |name, description|
  Category.find_or_create_by!(name: name) do |category|
    category.description = description
  end
end

items = [
  # Gents Clothing
  ["Gents Shalwar Kameez", "GNT-SK", :set, "Gents Clothing"],
  ["Gents Kurta", "GNT-KURTA", :pcs, "Gents Clothing"],
  ["Gents Waistcoat", "GNT-WAISTCOAT", :pcs, "Gents Clothing"],
  ["Gents Shirt", "GNT-SHIRT", :pcs, "Gents Clothing"],
  ["Gents T-Shirt", "GNT-TSHIRT", :pcs, "Gents Clothing"],
  ["Gents Polo Shirt", "GNT-POLO", :pcs, "Gents Clothing"],
  ["Gents Jeans", "GNT-JEANS", :pcs, "Gents Clothing"],
  ["Gents Trousers", "GNT-TROUSER", :pcs, "Gents Clothing"],
  ["Gents Pants", "GNT-PANTS", :pcs, "Gents Clothing"],
  ["Gents Shorts", "GNT-SHORTS", :pcs, "Gents Clothing"],
  ["Gents Pajama", "GNT-PAJAMA", :pcs, "Gents Clothing"],
  ["Gents Undershirt", "GNT-UNDERSHIRT", :pcs, "Gents Clothing"],
  ["Gents Underwear", "GNT-UNDERWEAR", :pcs, "Gents Clothing"],
  ["Gents Vest", "GNT-VEST", :pcs, "Gents Clothing"],
  ["Gents Socks", "GNT-SOCKS", :pair, "Gents Clothing"],
  ["Gents Jacket", "GNT-JACKET", :pcs, "Gents Clothing"],
  ["Gents Sweater", "GNT-SWEATER", :pcs, "Gents Clothing"],
  ["Gents Hoodie", "GNT-HOODIE", :pcs, "Gents Clothing"],
  ["Gents Blazer", "GNT-BLAZER", :pcs, "Gents Clothing"],

  # Ladies Clothing
  ["Ladies Shalwar Kameez", "LAD-SK", :set, "Ladies Clothing"],
  ["Ladies Lawn Suit", "LAD-LAWN", :set, "Ladies Clothing"],
  ["Ladies Kurti", "LAD-KURTI", :pcs, "Ladies Clothing"],
  ["Ladies Shirt", "LAD-SHIRT", :pcs, "Ladies Clothing"],
  ["Ladies T-Shirt", "LAD-TSHIRT", :pcs, "Ladies Clothing"],
  ["Ladies Jeans", "LAD-JEANS", :pcs, "Ladies Clothing"],
  ["Ladies Trousers", "LAD-TROUSER", :pcs, "Ladies Clothing"],
  ["Ladies Leggings", "LAD-LEGGINGS", :pcs, "Ladies Clothing"],
  ["Ladies Palazzo", "LAD-PALAZZO", :pcs, "Ladies Clothing"],
  ["Ladies Dupatta", "LAD-DUPATTA", :pcs, "Ladies Clothing"],
  ["Ladies Scarf", "LAD-SCARF", :pcs, "Ladies Clothing"],
  ["Ladies Shawl", "LAD-SHAWL", :pcs, "Ladies Clothing"],
  ["Ladies Abaya", "LAD-ABAYA", :pcs, "Ladies Clothing"],
  ["Ladies Night Suit", "LAD-NIGHT-SUIT", :set, "Ladies Clothing"],
  ["Ladies Nighty", "LAD-NIGHTY", :pcs, "Ladies Clothing"],
  ["Ladies Bra", "LAD-BRA", :pcs, "Ladies Clothing"],
  ["Ladies Panty", "LAD-PANTY", :pcs, "Ladies Clothing"],
  ["Ladies Undershirt", "LAD-UNDERSHIRT", :pcs, "Ladies Clothing"],
  ["Ladies Socks", "LAD-SOCKS", :pair, "Ladies Clothing"],
  ["Ladies Jacket", "LAD-JACKET", :pcs, "Ladies Clothing"],
  ["Ladies Sweater", "LAD-SWEATER", :pcs, "Ladies Clothing"],

  # Kids Clothing
  ["Kids Shalwar Kameez", "KID-SK", :set, "Kids Clothing"],
  ["Kids T-Shirt", "KID-TSHIRT", :pcs, "Kids Clothing"],
  ["Kids Shirt", "KID-SHIRT", :pcs, "Kids Clothing"],
  ["Kids Jeans", "KID-JEANS", :pcs, "Kids Clothing"],
  ["Kids Trousers", "KID-TROUSER", :pcs, "Kids Clothing"],
  ["Kids Shorts", "KID-SHORTS", :pcs, "Kids Clothing"],
  ["Kids Frock", "KID-FROCK", :pcs, "Kids Clothing"],
  ["Kids Baby Suit", "KID-BABY-SUIT", :set, "Kids Clothing"],
  ["Kids Pajama", "KID-PAJAMA", :pcs, "Kids Clothing"],
  ["Kids Underwear", "KID-UNDERWEAR", :pcs, "Kids Clothing"],
  ["Kids Vest", "KID-VEST", :pcs, "Kids Clothing"],
  ["Kids Socks", "KID-SOCKS", :pair, "Kids Clothing"],
  ["Kids Jacket", "KID-JACKET", :pcs, "Kids Clothing"],
  ["Kids Sweater", "KID-SWEATER", :pcs, "Kids Clothing"],
  ["Kids Hoodie", "KID-HOODIE", :pcs, "Kids Clothing"],

  # Accessories
  ["Leather Belt", "ACC-BELT", :pcs, "Clothing Accessories"],
  ["Fabric Belt", "ACC-FABRIC-BELT", :pcs, "Clothing Accessories"],
  ["Cap", "ACC-CAP", :pcs, "Clothing Accessories"],
  ["Tie", "ACC-TIE", :pcs, "Clothing Accessories"],
  ["Handkerchief", "ACC-HANKY", :pcs, "Clothing Accessories"],
  ["Gloves", "ACC-GLOVES", :pair, "Clothing Accessories"],
  ["Wallet", "ACC-WALLET", :pcs, "Clothing Accessories"],

  # Uniforms
  ["School Uniform", "UNI-SCHOOL", :set, "Uniforms"],
  ["Office Uniform", "UNI-OFFICE", :set, "Uniforms"]
]

items.each do |name, sku, unit_of_measure, category_name|
  category = Category.find_by!(name: category_name)

  Item.find_or_create_by!(sku: sku) do |item|
    item.name = name
    item.product_kind = :finished_good
    item.unit_of_measure = unit_of_measure
    item.valuation_method = :fifo
    item.status = :active
    item.category_id = category.id
  end
end

puts "Finished garment items and categories initialized successfully!"