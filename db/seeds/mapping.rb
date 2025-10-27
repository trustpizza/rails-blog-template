# Future: Create sample mapping data
puts "Creating mapping data..."

# This file is ready for when you add mapping functionality
# For now, just create some sample roles and users

mapper = User.find_by(email: 'mapper@example.com')
if mapper
  puts "  Mapper user ready for mapping functionality"
  puts "  Current roles: #{mapper.user_roles.join(', ')}"
else
  puts "  Warning: No mapper user found. Run seeds/users.rb first."
end

# You can add mapping-specific seeds here later:
# - Map regions
# - Map data points
# - Mapping categories
# - etc.

puts "Mapping seeds completed (placeholder for now)"