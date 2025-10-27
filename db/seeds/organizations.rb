# Create sample organizations
puts "Creating organizations..."

acme_corp = Organization.find_or_create_by!(name: 'ACME Corporation') do |org|
  org.description = 'A leading technology company focused on innovative solutions and digital transformation.'
  puts "  Created ACME Corporation"
end

tech_startup = Organization.find_or_create_by!(name: 'TechStart Inc') do |org|
  org.description = 'A fast-growing startup specializing in mobile applications and cloud services.'
  puts "  Created TechStart Inc"
end

consulting_firm = Organization.find_or_create_by!(name: 'Consulting Solutions LLC') do |org|
  org.description = 'Professional consulting services for enterprise clients across various industries.'
  puts "  Created Consulting Solutions LLC"
end

puts "Organizations created: #{Organization.count} total"
puts "Organizations:"
Organization.all.each do |org|
  puts "  #{org.name}: #{org.description[0..50]}#{'...' if org.description.length > 50}"
end