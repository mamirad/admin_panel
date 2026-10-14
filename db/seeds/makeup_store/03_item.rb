# db/seeds/makeup_items.rb
# Run with: rails runner db/seeds/makeup_items.rb
#
# NOTE: Change product_kind and unit_of_measure values below
# to match the enums defined in your Item model.

# ---------- Helpers ----------
def code(str)
  str.upcase.gsub(/[^A-Z0-9]+/, '-').gsub(/^-|-$/, '')
end

ITEMS = []

# add(prefix, name, kind, uom, size = nil)
def add(prefix, name, kind, uom)
  ITEMS << {
    sku: "#{prefix}-#{code(name)}",
    name: name,
    product_kind: :finished_good,
    unit_of_measure: uom
  }
end

# ---------- 1. CREAMS & SKINCARE ----------
cream_types = [
  'Face Moisturizer', 'Day Cream', 'Night Cream', 'Anti-Aging Cream',
  'Whitening Cream', 'Eye Cream', 'Hand Cream', 'Foot Cream',
  'Body Lotion', 'Body Butter', 'Cold Cream', 'Acne Cream',
  'Sunscreen SPF 30', 'Sunscreen SPF 50', 'Sunscreen SPF 70',
  'BB Cream', 'CC Cream', 'Neck Cream', 'Stretch Mark Cream',
  'Dark Spot Corrector Cream', 'Pore Minimizing Cream', 'Repair Cream'
]
cream_ingredients = [
  'Aloe Vera', 'Vitamin C', 'Hyaluronic Acid', 'Collagen', 'Niacinamide',
  'Shea Butter', 'Almond Oil', 'Rose', 'Retinol', 'Cocoa Butter'
]
cream_sizes = %w[30ml 50ml 100ml 200ml]

cream_types.each do |type|
  cream_ingredients.each do |ingredient|
    cream_sizes.each do |size|
      add('CRM', "#{ingredient} #{type} #{size}", :cream, :pcs)
    end
  end
end
# => 22 x 10 x 4 = 880 items

# ---------- 2. FACE MAKEUP ----------
foundation_shades = [
  'Porcelain', 'Ivory', 'Fair', 'Light Beige', 'Natural Beige', 'Warm Beige',
  'Sand', 'Honey', 'Golden', 'Tan', 'Caramel', 'Almond', 'Chestnut',
  'Mocha', 'Espresso', 'Deep Cocoa'
]
foundation_shades.each do |shade|
  add('FND', "Liquid Foundation #{shade}", :makeup, :pcs)
  add('FND', "Matte Foundation #{shade}", :makeup, :pcs)
  add('FND', "Compact Powder #{shade}", :makeup, :pcs)
  add('FND', "Concealer #{shade}", :makeup, :pcs)
  add('FND', "Stick Foundation #{shade}", :makeup, :pcs)
end
# => 16 x 5 = 80 items

%w[Translucent Banana Rose Peach Lavender Green].each do |t|
  add('PWD', "Loose Setting Powder #{t}", :makeup, :pcs)
end

blush_shades = ['Peach', 'Coral', 'Rose Pink', 'Berry', 'Mauve', 'Nude', 'Plum', 'Apricot']
blush_shades.each do |s|
  add('BLH', "Powder Blush #{s}", :makeup, :pcs)
  add('BLH', "Cream Blush #{s}", :makeup, :pcs)
end

['Gold', 'Champagne', 'Rose Gold', 'Pearl', 'Bronze', 'Copper'].each do |s|
  add('HLT', "Highlighter #{s}", :makeup, :pcs)
end
['Light', 'Medium', 'Deep'].each { |s| add('BRZ', "Bronzer #{s}", :makeup, :pcs) }
['Light', 'Medium', 'Deep'].each { |s| add('CNT', "Contour Stick #{s}", :makeup, :pcs) }

['Mattifying', 'Hydrating', 'Pore Filling', 'Illuminating', 'Long Wear'].each do |t|
  add('PRM', "#{t} Face Primer", :makeup, :pcs)
end
['Matte Finish', 'Dewy Finish', 'Long Lasting', 'Hydrating'].each do |t|
  add('SPR', "Setting Spray #{t}", :makeup, :pcs)
end

# ---------- 3. LIPS ----------
lip_shades = [
  'Classic Red', 'Ruby Red', 'Cherry', 'Wine', 'Burgundy', 'Berry', 'Plum',
  'Nude', 'Peach Nude', 'Brown Nude', 'Rose', 'Dusty Rose', 'Hot Pink',
  'Baby Pink', 'Fuchsia', 'Coral', 'Orange', 'Mauve', 'Mocha', 'Brick',
  'Maroon', 'Purple', 'Magenta', 'Tangerine', 'Raspberry', 'Caramel',
  'Terracotta', 'Pink Nude', 'Cocoa', 'Black Cherry'
]
lip_shades.each do |shade|
  add('LIP', "Matte Lipstick #{shade}", :makeup, :pcs)
  add('LIP', "Creamy Lipstick #{shade}", :makeup, :pcs)
  add('LIP', "Liquid Lipstick #{shade}", :makeup, :pcs)
  add('LIP', "Lip Gloss #{shade}", :makeup, :pcs)
  add('LIP', "Lip Liner #{shade}", :makeup, :pcs)
  add('LIP', "Lip Tint #{shade}", :makeup, :pcs)
end
# => 30 x 6 = 180 items

['Strawberry', 'Cherry', 'Mint', 'Vanilla', 'Honey', 'Coconut', 'Plain'].each do |f|
  add('LPB', "Lip Balm #{f}", :makeup, :pcs)
end

# ---------- 4. EYES ----------
%w[Black Brown Blue Green Grey White Gold].each do |c|
  add('EYE', "Eyeliner Pencil #{c}", :makeup, :pcs)
  add('EYE', "Liquid Eyeliner #{c}", :makeup, :pcs)
  add('EYE', "Gel Eyeliner #{c}", :makeup, :pcs)
end
%w[Black Brown Blue].each do |c|
  add('EYE', "Kajal #{c}", :makeup, :pcs)
  add('EYE', "Waterproof Mascara #{c}", :makeup, :pcs)
  add('EYE', "Volumizing Mascara #{c}", :makeup, :pcs)
  add('EYE', "Lengthening Mascara #{c}", :makeup, :pcs)
end
['Dark Brown', 'Medium Brown', 'Light Brown', 'Black', 'Grey', 'Blonde'].each do |c|
  add('BRW', "Eyebrow Pencil #{c}", :makeup, :pcs)
  add('BRW', "Eyebrow Gel #{c}", :makeup, :pcs)
  add('BRW', "Eyebrow Powder #{c}", :makeup, :pcs)
end

eyeshadow_themes = [
  'Nude', 'Smokey', 'Sunset', 'Rose Gold', 'Neutral Brown', 'Galaxy',
  'Glitter', 'Berry', 'Earth Tone', 'Pastel', 'Bold Color', 'Matte'
]
eyeshadow_themes.each do |t|
  [9, 12, 18, 24].each do |n|
    add('EYS', "Eyeshadow Palette #{t} #{n} Colors", :makeup, :pcs)
  end
end
# => 12 x 4 = 48 items

%w[Natural Dramatic Volume Wispy Cat-Eye].each do |s|
  add('LSH', "False Eyelashes #{s}", :makeup, :pair)
end
add('LSH', 'Eyelash Glue Clear', :makeup, :pcs)
add('LSH', 'Eyelash Glue Black', :makeup, :pcs)

# ---------- 5. NAILS ----------
nail_colors = [
  'Red', 'Ruby', 'Cherry', 'Wine', 'Maroon', 'Burgundy', 'Pink', 'Hot Pink',
  'Baby Pink', 'Rose', 'Coral', 'Peach', 'Orange', 'Yellow', 'Green', 'Mint',
  'Olive', 'Teal', 'Blue', 'Navy', 'Sky Blue', 'Purple', 'Lavender', 'Lilac',
  'Nude', 'Beige', 'Brown', 'Black', 'White', 'Grey', 'Silver', 'Gold',
  'Glitter Gold', 'Glitter Silver', 'Glitter Pink', 'Holographic'
]
nail_colors.each do |c|
  add('NLP', "Nail Polish #{c}", :makeup, :pcs)
  add('NLP', "Gel Nail Polish #{c}", :makeup, :pcs)
end
# => 36 x 2 = 72 items

['Clear Top Coat', 'Matte Top Coat', 'Base Coat', 'Quick Dry Top Coat',
 'Nail Polish Remover', 'Acetone Remover', 'Cuticle Oil', 'Nail Hardener',
 'Nail Strengthener', 'Nail Art Stickers', 'Nail Files Pack', 'Nail Buffer'].each do |n|
  add('NLC', n, :makeup, :pcs)
end

# ---------- 6. REMOVERS & CLEANSERS ----------
['Micellar Water', 'Makeup Remover Wipes', 'Cleansing Oil', 'Cleansing Balm',
 'Foaming Face Wash', 'Gel Face Wash', 'Eye Makeup Remover', 'Lip Makeup Remover',
 'Toner Rose', 'Toner Green Tea', 'Face Scrub', 'Face Mask Sheet',
 'Clay Mask', 'Charcoal Mask', 'Face Serum Vitamin C', 'Face Serum Hyaluronic',
 'Face Serum Niacinamide', 'Face Mist'].each do |n|
  add('CLN', n, :skincare, :pcs)
end

# ---------- 7. TOOLS & ACCESSORIES ----------
brushes = [
  'Foundation Brush', 'Powder Brush', 'Blush Brush', 'Contour Brush',
  'Highlighter Brush', 'Concealer Brush', 'Eyeshadow Brush', 'Blending Brush',
  'Crease Brush', 'Eyeliner Brush', 'Eyebrow Brush', 'Lip Brush',
  'Kabuki Brush', 'Fan Brush', 'Angled Brush', 'Stippling Brush'
]
brushes.each { |b| add('BRS', b, :accessory, :pcs) }
['5 Pcs', '8 Pcs', '12 Pcs', '15 Pcs', '24 Pcs'].each do |n|
  add('BRS', "Makeup Brush Set #{n}", :accessory, :set)
end

['Beauty Blender Pink', 'Beauty Blender Black', 'Makeup Sponge Wedge',
 'Powder Puff', 'Cotton Pads', 'Cotton Buds', 'Eyelash Curler',
 'Tweezers', 'Makeup Mirror', 'Makeup Bag Small', 'Makeup Bag Large',
 'Makeup Organizer', 'Brush Cleaner', 'Hair Clips', 'Headband Spa',
 'Face Roller Jade', 'Gua Sha Stone', 'Sharpener'].each do |n|
  add('ACC', n, :accessory, :pcs)
end

# ---------- 8. FRAGRANCE & HAIR ----------
%w[Floral Fruity Woody Musk Vanilla Oud Citrus Ocean].each do |f|
  [30, 50, 100].each do |ml|
    add('PRF', "Perfume #{f} #{ml}ml", :fragrance, :pcs)
  end
  add('PRF', "Body Mist #{f} 200ml", :fragrance, :pcs)
end

['Shampoo', 'Conditioner', 'Hair Oil', 'Hair Serum', 'Hair Mask', 'Hair Spray'].each do |t|
  %w[100ml 250ml 500ml].each do |s|
    add('HAR', "#{t} #{s}", :haircare, :pcs)
  end
end

# ---------- Create records ----------
puts "Preparing #{ITEMS.size} items..."

duplicates = ITEMS.group_by { |i| i[:sku] }.select { |_, v| v.size > 1 }.keys
puts "WARNING: duplicate SKUs found (will be created once): #{duplicates.first(10).join(', ')}" if duplicates.any?

created = 0
ITEMS.uniq { |i| i[:sku] }.each do |data|
  item = Item.find_or_create_by!(sku: data[:sku]) do |i|
    i.name = data[:name]
    i.product_kind = data[:product_kind]
    i.unit_of_measure = data[:unit_of_measure]
    i.valuation_method = :fifo
    i.status = :active
  end
  created += 1 if item.previously_new_record?
end

puts "Done. Newly created: #{created}, total in file: #{ITEMS.uniq { |i| i[:sku] }.size}"