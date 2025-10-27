# Create sample users
puts "Creating users..."

# Get organizations for assignment
acme = Organization.find_by(name: 'ACME Corporation')
techstart = Organization.find_by(name: 'TechStart Inc')
consulting = Organization.find_by(name: 'Consulting Solutions LLC')

# Create superadmin (can manage all organizations)
superadmin = User.find_or_create_by!(email: 'superadmin@example.com') do |user|
  user.password = 'password'
  user.organization = acme  # Superadmins still need an organization
  puts "  Created superadmin user"
end
superadmin.assign_role('superadmin') unless superadmin.has_role?(:superadmin)

# Create admin for ACME Corp
admin = User.find_or_create_by!(email: 'admin@example.com') do |user|
  user.password = 'password'
  user.organization = acme
  puts "  Created admin user"
end
admin.assign_role('admin') unless admin.has_role?(:admin)

# Create author for TechStart
author = User.find_or_create_by!(email: 'author@example.com') do |user|
  user.password = 'password'
  user.organization = techstart
  puts "  Created author user"
end
author.assign_role('author') unless author.has_role?(:author)

# Create publisher for ACME Corp
publisher = User.find_or_create_by!(email: 'publisher@example.com') do |user|
  user.password = 'password'
  user.organization = acme
  puts "  Created publisher user"
end
publisher.assign_role('publisher') unless publisher.has_role?(:publisher)

# Create a mapper user for consulting firm
mapper = User.find_or_create_by!(email: 'mapper@example.com') do |user|
  user.password = 'password'
  user.organization = consulting
  puts "  Created mapper user"
end
mapper.assign_role('mapper') unless mapper.has_role?(:mapper)

# Create a viewer user for TechStart
viewer = User.find_or_create_by!(email: 'viewer@example.com') do |user|
  user.password = 'password'
  user.organization = techstart
  puts "  Created viewer user"
end
viewer.assign_role('viewer') unless viewer.has_role?(:viewer)

puts "Users created: #{User.count} total"
puts "User roles and organizations:"
User.all.each do |user|
  puts "  #{user.email}: #{user.role} at #{user.organization.name}"
end