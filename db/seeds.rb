Dir[File.join(Rails.root, 'db', 'seeds', '01_chart_of_accounts')].sort.each do |seed_file|
  puts "Seeding data from #{File.basename(seed_file)}..."
  load seed_file
end