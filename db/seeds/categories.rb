# Create categories
puts "Creating categories..."

sports = Category.find_or_create_by!(name: 'Sports', slug: 'sports') do |cat|
  puts "  Created Sports category"
end

football = Category.find_or_create_by!(name: 'Football', slug: 'football', parent: sports) do |cat|
  puts "  Created Football category"
end

nfl = Category.find_or_create_by!(name: 'NFL', slug: 'nfl', parent: football) do |cat|
  puts "  Created NFL category"
end

college_football = Category.find_or_create_by!(name: 'College Football', slug: 'college-football', parent: football) do |cat|
  puts "  Created College Football category"
end

basketball = Category.find_or_create_by!(name: 'Basketball', slug: 'basketball', parent: sports) do |cat|
  puts "  Created Basketball category"
end

technology = Category.find_or_create_by!(name: 'Technology', slug: 'technology') do |cat|
  puts "  Created Technology category"
end

programming = Category.find_or_create_by!(name: 'Programming', slug: 'programming', parent: technology) do |cat|
  puts "  Created Programming category"
end

ruby = Category.find_or_create_by!(name: 'Ruby', slug: 'ruby', parent: programming) do |cat|
  puts "  Created Ruby category"
end

javascript = Category.find_or_create_by!(name: 'JavaScript', slug: 'javascript', parent: programming) do |cat|
  puts "  Created JavaScript category"
end

puts "Categories created: #{Category.count} total"