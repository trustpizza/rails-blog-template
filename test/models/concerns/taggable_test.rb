require "test_helper"

class TaggableTest < ActiveSupport::TestCase
  # Test the Taggable concern using both Post and User models
  
  def setup
    @post = posts(:published_post)
    @user = users(:author)
  end

  # Test inclusion in models
  test "should be included in Post model" do
    assert Post.included_modules.include?(Taggable)
  end

  test "should be included in User model" do
    assert User.included_modules.include?(Taggable)
  end

  # Test associations
  test "should add taggings association to including models" do
    assert_respond_to @post, :taggings
    assert_respond_to @user, :taggings
    
    assert @post.taggings.respond_to?(:as)
    assert @user.taggings.respond_to?(:as)
  end

  test "should add tags association to including models" do
    assert_respond_to @post, :tags
    assert_respond_to @user, :tags
  end

  # Test scopes
  test "should add with_tag scope to including models" do
    # Add some tags for testing
    @post.add_tag('test-scope')
    @user.add_tag('test-scope')
    
    post_results = Post.with_tag('test-scope')
    user_results = User.with_tag('test-scope')
    
    assert_includes post_results, @post
    assert_includes user_results, @user
  end

  test "should add with_any_tags scope to including models" do
    @post.tag_names = ['ruby', 'programming']
    @post.save!
    
    @user.tag_names = ['javascript', 'frontend']
    @user.save!
    
    post_results = Post.with_any_tags(['ruby', 'python'])
    user_results = User.with_any_tags(['javascript', 'backend'])
    
    assert_includes post_results, @post
    assert_includes user_results, @user
  end

  test "should add with_all_tags scope to including models" do
    @post.tag_names = ['ruby', 'programming', 'tutorial']
    @post.save!
    
    @user.tag_names = ['ruby', 'expert', 'mentor']
    @user.save!
    
    post_results = Post.with_all_tags(['ruby', 'programming'])
    user_results = User.with_all_tags(['ruby', 'expert'])
    
    assert_includes post_results, @post
    assert_includes user_results, @user
    
    # Should not include when missing one of the required tags
    post_results_missing = Post.with_all_tags(['ruby', 'programming', 'python'])
    user_results_missing = User.with_all_tags(['ruby', 'expert', 'backend'])
    
    assert_not_includes post_results_missing, @post
    assert_not_includes user_results_missing, @user
  end

  # Test instance methods
  test "should provide tag_names method" do
    @post.tags.create!(name: 'test1')
    @post.tags.create!(name: 'test2')
    
    tag_names = @post.tag_names
    assert_includes tag_names, 'test1'
    assert_includes tag_names, 'test2'
  end

  test "should provide tag_names= method" do
    @post.tag_names = ['new1', 'new2', 'new3']
    @post.save!
    
    assert_equal ['new1', 'new2', 'new3'].sort, @post.tag_names.sort
  end

  test "should handle duplicate tag names in tag_names=" do
    @post.tag_names = ['ruby', 'ruby', 'programming']
    @post.save!
    
    # Should only create unique tags
    assert_equal ['ruby', 'programming'].sort, @post.tag_names.sort
  end

  test "should trim whitespace in tag_names=" do
    @post.tag_names = [' ruby ', '  programming  ', 'testing']
    @post.save!
    
    assert_equal ['ruby', 'programming', 'testing'].sort, @post.tag_names.sort
  end

  test "should provide add_tag method" do
    @post.add_tag('new-tag')
    assert @post.has_tag?('new-tag')
  end

  test "should not add duplicate tags with add_tag" do
    @post.add_tag('unique-tag')
    @post.add_tag('unique-tag')
    
    tag_count = @post.tags.where(name: 'unique-tag').count
    assert_equal 1, tag_count
  end

  test "should provide remove_tag method" do
    @post.add_tag('removable-tag')
    assert @post.has_tag?('removable-tag')
    
    @post.remove_tag('removable-tag')
    assert_not @post.has_tag?('removable-tag')
  end

  test "should handle removing non-existent tag gracefully" do
    assert_nothing_raised do
      @post.remove_tag('non-existent-tag')
    end
  end

  test "should provide has_tag? method" do
    @post.add_tag('check-tag')
    
    assert @post.has_tag?('check-tag')
    assert_not @post.has_tag?('non-existent-tag')
  end

  test "should provide tagged_with? method" do
    @post.tag_names = ['ruby', 'programming', 'tutorial']
    @post.save!
    
    assert @post.tagged_with?(['ruby', 'programming'])
    assert @post.tagged_with?(['ruby'])
    assert_not @post.tagged_with?(['ruby', 'programming', 'python'])
    assert_not @post.tagged_with?(['python'])
  end

  test "should handle empty array in tagged_with?" do
    assert_not @post.tagged_with?([])
  end

  test "should provide tagged_with_any? method" do
    @post.tag_names = ['ruby', 'programming']
    @post.save!
    
    assert @post.tagged_with_any?(['ruby', 'python'])
    assert @post.tagged_with_any?(['python', 'programming'])
    assert @post.tagged_with_any?(['ruby'])
    assert_not @post.tagged_with_any?(['python', 'java'])
  end

  test "should handle empty array in tagged_with_any?" do
    assert_not @post.tagged_with_any?([])
  end

  # Test polymorphic behavior across models
  test "should work independently across different model types" do
    @post.tag_names = ['ruby', 'programming']
    @user.tag_names = ['ruby', 'expert']
    
    @post.save!
    @user.save!
    
    # Both should have ruby tag but different other tags
    assert @post.has_tag?('ruby')
    assert @user.has_tag?('ruby')
    
    assert @post.has_tag?('programming')
    assert_not @user.has_tag?('programming')
    
    assert @user.has_tag?('expert')
    assert_not @post.has_tag?('expert')
  end

  test "should create separate taggings for different model instances" do
    post1 = posts(:published_post)
    post2 = posts(:draft_post)
    
    post1.add_tag('shared-tag')
    post2.add_tag('shared-tag')
    
    # Should have separate taggings even with same tag
    assert post1.has_tag?('shared-tag')
    assert post2.has_tag?('shared-tag')
    
    post1_tagging = post1.taggings.joins(:tag).where(tags: { name: 'shared-tag' }).first
    post2_tagging = post2.taggings.joins(:tag).where(tags: { name: 'shared-tag' }).first
    
    assert_not_equal post1_tagging, post2_tagging
  end

  # Test edge cases
  test "should handle nil and empty string tag names gracefully" do
    # Should filter out nil and empty strings
    @post.tag_names = ['ruby', nil, '', '   ', 'programming']
    @post.save!
    
    expected_tags = ['ruby', 'programming']
    assert_equal expected_tags.sort, @post.tag_names.sort
  end

  test "should handle very long tag names" do
    long_tag_name = 'a' * 100
    @post.add_tag(long_tag_name)
    
    assert @post.has_tag?(long_tag_name)
  end

  test "should handle special characters in tag names" do
    special_tags = ['C++', 'web-development', 'tag with spaces', 'tag.with.dots']
    @post.tag_names = special_tags
    @post.save!
    
    special_tags.each do |tag|
      assert @post.has_tag?(tag), "Should have tag: #{tag}"
    end
  end

  # Test interaction with tag destruction
  test "should handle tag deletion gracefully" do
    tag = Tag.create!(name: 'temporary-tag')
    @post.tags << tag
    
    assert @post.has_tag?('temporary-tag')
    
    tag.destroy
    @post.reload
    
    assert_not @post.has_tag?('temporary-tag')
  end

  # Test case sensitivity
  test "should handle tag name case consistently" do
    @post.add_tag('Ruby')
    @post.add_tag('RUBY')
    @post.add_tag('ruby')
    
    # Behavior depends on implementation - should either:
    # 1. Create separate tags (case sensitive)
    # 2. Merge to same tag (case insensitive)
    
    ruby_variations = @post.tag_names.select { |name| name.downcase == 'ruby' }
    
    # Should have at least one ruby variant
    assert ruby_variations.any?
    
    # If case insensitive, should only have one
    # If case sensitive, might have multiple
    assert ruby_variations.length >= 1
  end
end