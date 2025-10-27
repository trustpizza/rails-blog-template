# Create tags
puts "Creating tags..."

blog_tags = [
  'tutorial', 'beginner', 'advanced', 'tips', 'guide',
  'rails', 'ruby', 'javascript', 'web-development',
  'sports', 'football', 'basketball', 'analytics'
]

blog_tags.each do |tag_name|
  tag = Tag.find_or_create_by!(name: tag_name) do |t|
    puts "  Created tag: #{tag_name}"
  end
end

puts "Tags created: #{Tag.count} total"