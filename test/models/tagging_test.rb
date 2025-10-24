require "test_helper"

class TaggingTest < ActiveSupport::TestCase
  test "should have valid fixture taggings" do
    assert taggings(:one).valid?
    assert taggings(:two).valid?
    assert taggings(:three).valid?
    assert taggings(:four).valid?
  end

  test "should require tag" do
    tagging = Tagging.new(taggable: posts(:published_post))
    assert_not tagging.valid?
    assert_includes tagging.errors[:tag], "must exist"
  end

  test "should require taggable" do
    tagging = Tagging.new(tag: tags(:ruby_tag))
    assert_not tagging.valid?
    assert_includes tagging.errors[:taggable], "must exist"
  end

  test "should belong to tag" do
    tagging = taggings(:one)
    assert_equal tags(:ruby_tag), tagging.tag
  end

  test "should belong to taggable polymorphically" do
    post_tagging = taggings(:one)
    user_tagging = taggings(:user_ruby_expertise)
    
    assert_equal posts(:published_post), post_tagging.taggable
    assert_equal 'Post', post_tagging.taggable_type
    
    assert_equal users(:author), user_tagging.taggable
    assert_equal 'User', user_tagging.taggable_type
  end

  test "should enforce unique combination of taggable and tag" do
    existing_tagging = taggings(:one)
    
    duplicate_tagging = Tagging.new(
      taggable: existing_tagging.taggable,
      tag: existing_tagging.tag
    )
    
    assert_not duplicate_tagging.valid?
    assert_includes duplicate_tagging.errors[:taggable_id], "has already been taken"
  end

  test "should allow same tag on different taggables" do
    tag = tags(:ruby_tag)
    post1 = posts(:published_post)
    post2 = posts(:draft_post)
    
    tagging1 = Tagging.new(taggable: post1, tag: tag)
    tagging2 = Tagging.new(taggable: post2, tag: tag)
    
    assert tagging1.valid?
    assert tagging2.valid?
  end

  test "should allow different tags on same taggable" do
    post = posts(:published_post)
    tag1 = tags(:ruby_tag)
    tag2 = tags(:tutorial)
    
    tagging1 = Tagging.new(taggable: post, tag: tag1)
    tagging2 = Tagging.new(taggable: post, tag: tag2)
    
    assert tagging1.valid?
    assert tagging2.valid?
  end

  test "should work with different taggable types" do
    tag = tags(:ruby_tag)
    post = posts(:published_post)
    user = users(:author)
    
    post_tagging = Tagging.new(taggable: post, tag: tag)
    user_tagging = Tagging.new(taggable: user, tag: tag)
    
    assert post_tagging.valid?
    assert user_tagging.valid?
    
    post_tagging.save!
    user_tagging.save!
    
    assert_equal 'Post', post_tagging.taggable_type
    assert_equal 'User', user_tagging.taggable_type
  end

  # Test polymorphic behavior
  test "should correctly identify taggable type and id" do
    post = posts(:published_post)
    tag = tags(:tutorial)
    
    tagging = Tagging.create!(taggable: post, tag: tag)
    
    assert_equal post.id, tagging.taggable_id
    assert_equal 'Post', tagging.taggable_type
    assert_equal post, tagging.taggable
  end

  test "should handle different model types correctly" do
    user = users(:author)
    tag = tags(:programming)
    
    tagging = Tagging.create!(taggable: user, tag: tag)
    
    assert_equal user.id, tagging.taggable_id
    assert_equal 'User', tagging.taggable_type
    assert_equal user, tagging.taggable
  end

  # Test edge cases
  test "should handle nil taggable gracefully" do
    tagging = Tagging.new(tag: tags(:ruby_tag), taggable: nil)
    assert_not tagging.valid?
  end

  test "should handle nil tag gracefully" do
    tagging = Tagging.new(taggable: posts(:published_post), tag: nil)
    assert_not tagging.valid?
  end

  # Test scoped uniqueness
  test "should validate uniqueness within scope correctly" do
    tag = tags(:ruby_tag)
    post = posts(:published_post)
    user = users(:author)
    
    # Same tag can be applied to different types of objects
    post_tagging = Tagging.create!(taggable: post, tag: tag)
    user_tagging = Tagging.create!(taggable: user, tag: tag)
    
    assert post_tagging.persisted?
    assert user_tagging.persisted?
    
    # But not twice to the same object
    duplicate_post_tagging = Tagging.new(taggable: post, tag: tag)
    assert_not duplicate_post_tagging.valid?
  end

  test "should allow creating tagging with string attributes" do
    # Test direct attribute assignment (as might happen in forms)
    tagging = Tagging.new
    tagging.taggable_type = 'Post'
    tagging.taggable_id = posts(:draft_post).id
    tagging.tag = tags(:beginner)
    
    assert tagging.valid?
    tagging.save!
    
    assert_equal posts(:draft_post), tagging.taggable
  end

  # Test cascading deletes
  test "should be deleted when taggable is deleted" do
    post = posts(:published_post)
    tagging_ids = post.taggings.pluck(:id)
    
    assert tagging_ids.any?
    post.destroy
    
    tagging_ids.each do |id|
      assert_nil Tagging.find_by(id: id)
    end
  end

  test "should be deleted when tag is deleted" do
    tag = tags(:ruby_tag)
    tagging_ids = tag.taggings.pluck(:id)
    
    assert tagging_ids.any?
    tag.destroy
    
    tagging_ids.each do |id|
      assert_nil Tagging.find_by(id: id)
    end
  end
end
