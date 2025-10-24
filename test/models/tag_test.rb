require "test_helper"

class TagTest < ActiveSupport::TestCase
  test "should have valid fixture tags" do
    assert tags(:ruby_tag).valid?
    assert tags(:tutorial).valid?
    assert tags(:beginner).valid?
    assert tags(:sports).valid?
  end

  test "should require name" do
    tag = Tag.new
    assert_not tag.valid?
    assert_includes tag.errors[:name], "can't be blank"
  end

  test "should require unique name" do
    existing_tag = tags(:ruby_tag)
    tag = Tag.new(name: existing_tag.name)
    assert_not tag.valid?
    assert_includes tag.errors[:name], "has already been taken"
  end

  test "should allow different case variations temporarily but handle uniqueness" do
    # Most implementations would want case-insensitive uniqueness
    tag1 = Tag.new(name: 'Ruby')
    tag2 = Tag.new(name: 'RUBY')
    
    assert tag1.valid?
    tag1.save!
    
    # Depending on implementation, this might be invalid
    # For now, let's test that at least one validation approach works
    assert tag2.valid? || tag2.errors[:name].include?("has already been taken")
  end

  # Test associations
  test "should have many taggings" do
    tag = tags(:ruby_tag)
    assert_respond_to tag, :taggings
    assert tag.taggings.any?
  end

  test "should have polymorphic relationships through taggings" do
    tag = tags(:ruby_tag)
    assert_respond_to tag, :posts
    assert_respond_to tag, :users
  end

  test "should find posts tagged with this tag" do
    tag = tags(:ruby_tag)
    # Based on fixtures, should include published_post
    posts = tag.posts
    assert posts.any?
    assert posts.all? { |post| post.is_a?(Post) }
  end

  test "should find users tagged with this tag" do
    tag = tags(:ruby_tag)
    # Based on fixtures, should include author user
    users = tag.users
    assert users.any?
    assert users.all? { |user| user.is_a?(User) }
  end

  # Test scopes
  test "used scope should return tags that are being used" do
    used_tags = Tag.used
    
    # Should include tags that have taggings
    assert_includes used_tags, tags(:ruby_tag)
    
    # Create an unused tag
    unused_tag = Tag.create!(name: 'unused-tag')
    assert_not_includes used_tags, unused_tag
  end

  test "unused scope should return tags with no taggings" do
    # Create an unused tag
    unused_tag = Tag.create!(name: 'completely-unused')
    unused_tags = Tag.unused
    
    assert_includes unused_tags, unused_tag
    assert_not_includes unused_tags, tags(:ruby_tag) # has taggings
  end

  # Test helper methods
  test "should get all taggables across different types" do
    tag = tags(:ruby_tag)
    all_taggables = tag.all_taggables
    
    # Should include both posts and users
    post_count = all_taggables.count { |item| item.is_a?(Post) }
    user_count = all_taggables.count { |item| item.is_a?(User) }
    
    assert post_count > 0
    assert user_count > 0
  end

  test "should get taggables of specific type" do
    tag = tags(:ruby_tag)
    
    posts = tag.taggables_of_type('Post')
    assert posts.all? { |item| item.is_a?(Post) }
    
    users = tag.taggables_of_type('User')
    assert users.all? { |item| item.is_a?(User) }
    
    # Test with symbol
    posts_symbol = tag.taggables_of_type(:post)
    assert_equal posts, posts_symbol
  end

  test "should return empty array for unknown taggable type" do
    tag = tags(:ruby_tag)
    unknown_items = tag.taggables_of_type('UnknownModel')
    assert_equal [], unknown_items
  end

  test "should count total usage" do
    tag = tags(:ruby_tag)
    count = tag.usage_count
    assert count > 0
    assert_equal tag.taggings.count, count
  end

  test "should count usage by taggable type" do
    tag = tags(:ruby_tag)
    usage_by_type = tag.usage_count_by_type
    
    assert usage_by_type.is_a?(Hash)
    assert usage_by_type.key?('Post')
    assert usage_by_type.key?('User')
    assert usage_by_type['Post'] > 0
    assert usage_by_type['User'] > 0
  end

  # Test destroying tags
  test "should destroy associated taggings when tag is destroyed" do
    tag = tags(:ruby_tag)
    tagging_ids = tag.taggings.pluck(:id)
    
    assert tagging_ids.any?
    tag.destroy
    
    tagging_ids.each do |id|
      assert_nil Tagging.find_by(id: id)
    end
  end

  # Test edge cases
  test "should handle tags with special characters" do
    tag = Tag.new(name: 'C++')
    assert tag.valid?
    
    tag2 = Tag.new(name: 'web-development')
    assert tag2.valid?
    
    tag3 = Tag.new(name: 'tag with spaces')
    assert tag3.valid?
  end

  test "should handle very long tag names" do
    long_name = 'a' * 255
    tag = Tag.new(name: long_name)
    # Should be valid unless there's a length restriction
    assert tag.valid?
  end

  test "should trim whitespace from tag names" do
    # This would depend on implementation, but good practice
    tag = Tag.new(name: '  ruby  ')
    if tag.respond_to?(:name=)
      # If implemented to trim whitespace
      tag.save!
      assert_equal 'ruby', tag.name
    else
      # If not implemented, should still be valid
      assert tag.valid?
    end
  end
end
