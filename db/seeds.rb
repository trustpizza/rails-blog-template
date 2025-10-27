# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

puts "🌱 Starting database seeding..."
puts

# Load individual seed files in order
seed_files = [
  'roles',
  'organizations',
  'users', 
  'categories',
  'tags',
  'posts'
]

seed_files.each do |seed_file|
  puts "📂 Loading #{seed_file} seeds..."
  load Rails.root.join('db', 'seeds', "#{seed_file}.rb")
  puts
end

puts "✅ Database seeding completed!"
puts
puts "Summary:"
puts "  Roles: #{Role.count}"
puts "  Organizations: #{Organization.count}"
puts "  Users: #{User.count}"
puts "  Categories: #{Category.count}"
puts "  Tags: #{Tag.count}"
puts "  Posts: #{Post.count} (#{Post.published.count} published, #{Post.drafts.count} drafts)"