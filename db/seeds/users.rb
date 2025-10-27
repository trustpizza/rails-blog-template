# Create sample users
puts "Creating users..."

admin = User.find_or_create_by!(email: 'admin@example.com') do |user|
  user.password = 'password'
  puts "  Created admin user"
end
admin.assign_role('admin') unless admin.has_role?(:admin)

author = User.find_or_create_by!(email: 'author@example.com') do |user|
  user.password = 'password'
  puts "  Created author user"
end
author.assign_role('author') unless author.has_role?(:author)

publisher = User.find_or_create_by!(email: 'publisher@example.com') do |user|
  user.password = 'password'
  puts "  Created publisher user"
end
publisher.assign_role('publisher') unless publisher.has_role?(:publisher)

# Create a mapper user for future mapping functionality
mapper = User.find_or_create_by!(email: 'mapper@example.com') do |user|
  user.password = 'password'
  puts "  Created mapper user"
end
mapper.assign_role('mapper') unless mapper.has_role?(:mapper)

# Create a viewer user
viewer = User.find_or_create_by!(email: 'viewer@example.com') do |user|
  user.password = 'password'
  puts "  Created viewer user"
end
viewer.assign_role('viewer') unless viewer.has_role?(:viewer)

puts "Users created: #{User.count} total"
puts "User roles:"
User.all.each do |user|
  puts "  #{user.email}: #{user.role}"
end