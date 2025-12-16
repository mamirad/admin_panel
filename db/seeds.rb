Dir[File.join(Rails.root, 'db', 'seeds', '03_tax_rates.rb')].sort.each do |seed_file|
  puts "Seeding data from #{File.basename(seed_file)}..."
  load seed_file
end