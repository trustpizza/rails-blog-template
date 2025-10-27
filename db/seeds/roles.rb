# Create default roles
puts "Creating roles..."
default_roles = %w[admin publisher author viewer mapper map_reviewer map_admin superadmin]
default_roles.each do |role_name|
  role = Role.find_or_create_by(name: role_name)
  puts "  #{role.persisted? ? 'Found' : 'Created'} role: #{role_name}"
end

puts "Roles created: #{Role.count} total"