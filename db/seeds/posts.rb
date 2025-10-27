# Create sample blog posts
puts "Creating blog posts..."

admin = User.find_by(email: 'admin@example.com')
author = User.find_by(email: 'author@example.com')
publisher = User.find_by(email: 'publisher@example.com')

return unless admin && author && publisher

# Published posts
post1 = Post.find_or_create_by!(
  title: 'Getting Started with Ruby on Rails',
  slug: 'getting-started-with-rails'
) do |post|
  post.author = author
  post.category = Category.find_by(name: 'Ruby')
  post.content = 'This is a comprehensive guide to getting started with Ruby on Rails...'
  post.published = true
  post.published_at = 2.days.ago
  puts "  Created Rails tutorial post"
end
post1.tag_names = ['tutorial', 'beginner', 'rails', 'ruby']

post2 = Post.find_or_create_by!(
  title: 'Advanced JavaScript Techniques',
  slug: 'advanced-javascript-techniques'
) do |post|
  post.author = publisher
  post.category = Category.find_by(name: 'JavaScript')
  post.content = 'Explore advanced JavaScript patterns and techniques...'
  post.published = true
  post.published_at = 1.day.ago
  puts "  Created JavaScript tutorial post"
end
post2.tag_names = ['tutorial', 'advanced', 'javascript', 'web-development']

# Draft post
draft_post = Post.find_or_create_by!(
  title: 'Advanced Basketball Analytics',
  slug: 'basketball-analytics'
) do |post|
  post.author = author
  post.category = Category.find_by(name: 'Basketball')
  post.content = 'Deep dive into basketball analytics and statistics...'
  post.published = false
  puts "  Created draft post"
end
draft_post.tag_names = ['sports', 'basketball', 'analytics', 'advanced']

puts "Posts created: #{Post.count} total (#{Post.published.count} published, #{Post.drafts.count} drafts)"