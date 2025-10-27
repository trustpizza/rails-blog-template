# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

# Create default roles
default_roles = %w[admin publisher author viewer mapper map_reviewer map_admin]
default_roles.each do |role_name|
  Role.find_or_create_by(name: role_name)
end

# Create sample users
admin = User.find_or_create_by!(email: 'admin@example.com') do |user|
  user.password = 'password'
end
admin.assign_role('admin')

author = User.find_or_create_by!(email: 'author@example.com') do |user|
  user.password = 'password'
end
author.assign_role('author')

publisher = User.find_or_create_by!(email: 'publisher@example.com') do |user|
  user.password = 'password'
end
publisher.assign_role('publisher')

# Create nested categories
sports = Category.find_or_create_by!(name: 'Sports', slug: 'sports')
football = Category.find_or_create_by!(name: 'Football', slug: 'football', parent: sports)
basketball = Category.find_or_create_by!(name: 'Basketball', slug: 'basketball', parent: sports)
nfl = Category.find_or_create_by!(name: 'NFL', slug: 'nfl', parent: football)
college_football = Category.find_or_create_by!(name: 'College Football', slug: 'college-football', parent: football)

technology = Category.find_or_create_by!(name: 'Technology', slug: 'technology')
programming = Category.find_or_create_by!(name: 'Programming', slug: 'programming', parent: technology)
ruby = Category.find_or_create_by!(name: 'Ruby', slug: 'ruby', parent: programming)
javascript = Category.find_or_create_by!(name: 'JavaScript', slug: 'javascript', parent: programming)

# Create tags
sport_tag = Tag.find_or_create_by!(name: 'sports')
tutorial_tag = Tag.find_or_create_by!(name: 'tutorial')
news_tag = Tag.find_or_create_by!(name: 'news')
beginner_tag = Tag.find_or_create_by!(name: 'beginner')
advanced_tag = Tag.find_or_create_by!(name: 'advanced')

# Create sample posts
nfl_post = Post.find_or_create_by!(slug: 'nfl-season-recap') do |post|
  post.title = 'NFL Season Recap'
  post.author = author
  post.category = nfl
  post.published = true
  post.published_at = 1.week.ago
  post.content = 'A comprehensive recap of this NFL season...'
end
nfl_post.tags = [sport_tag, news_tag]

ruby_tutorial = Post.find_or_create_by!(slug: 'ruby-blocks-guide') do |post|
  post.title = 'Understanding Ruby Blocks'
  post.author = author
  post.category = ruby
  post.published = true
  post.published_at = 3.days.ago
  post.content = 'Learn how to use Ruby blocks effectively...'
end
ruby_tutorial.tags = [tutorial_tag, beginner_tag]

basketball_post = Post.find_or_create_by!(slug: 'basketball-analytics') do |post|
  post.title = 'Advanced Basketball Analytics'
  post.author = author
  post.category = basketball
  post.published = false
  post.content = 'Deep dive into modern basketball statistics...'
end
basketball_post.tags = [sport_tag, advanced_tag]

puts "Created #{User.count} users"
puts "Created #{Category.count} categories"
puts "Created #{Tag.count} tags"
puts "Created #{Post.count} posts"
puts "\nCategory hierarchy:"
Category.root_categories.each do |category|
  puts "- #{category.name}"
  category.children.each do |child|
    puts "  - #{child.name}"
    child.children.each do |grandchild|
      puts "    - #{grandchild.name}"
    end
  end
end
