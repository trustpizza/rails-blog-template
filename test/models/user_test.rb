require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "should have valid fixture users" do
    assert users(:admin).valid?
    assert users(:author).valid?
    assert users(:publisher).valid?
    assert users(:viewer).valid?
  end

  test "should require email" do
    user = User.new(password: 'password123')
    assert_not user.valid?
    assert_includes user.errors[:email], "can't be blank"
  end

  test "should require unique email" do
    user = User.new(email: users(:admin).email, password: 'password123')
    assert_not user.valid?
    assert_includes user.errors[:email], "has already been taken"
  end

  test "should require valid email format" do
    user = User.new(email: 'invalid-email', password: 'password123')
    assert_not user.valid?
    assert_includes user.errors[:email], "is invalid"
  end

  test "should require password" do
    user = User.new(email: 'test@example.com')
    assert_not user.valid?
    assert_includes user.errors[:password], "can't be blank"
  end

  test "should have default viewer role" do
    user = User.new(email: 'test@example.com', password: 'password123')
    assert_equal 'viewer', user.role
  end

  # Test role methods
  test "should correctly identify admin users" do
    assert users(:admin).has_role?(:admin)
    assert_not users(:author).has_role?(:admin)
    assert_not users(:publisher).has_role?(:admin)
    assert_not users(:viewer).has_role?(:admin)
  end

  test "should correctly identify publisher users" do
    assert users(:publisher).has_role?(:publisher)
    assert_not users(:admin).has_role?(:publisher)
    assert_not users(:author).has_role?(:publisher)
    assert_not users(:viewer).has_role?(:publisher)
  end

  test "should correctly identify author users" do
    assert users(:author).has_role?(:author)
    assert_not users(:admin).has_role?(:author)
    assert_not users(:publisher).has_role?(:author)
    assert_not users(:viewer).has_role?(:author)
  end

  test "should correctly identify viewer users" do
    assert users(:viewer).has_role?(:viewer)
    assert_not users(:admin).has_role?(:viewer)
    assert_not users(:publisher).has_role?(:viewer)
    assert_not users(:author).has_role?(:viewer)
  end

  # Test post associations
  test "should have many posts as author" do
    author = users(:author)
    assert_includes author.posts, posts(:published_post)
    assert_includes author.posts, posts(:draft_post)
  end

  test "should destroy posts when user is deleted" do
    author = users(:author)
    post = posts(:published_post)
    post_id = post.id
    
    assert_equal author, post.author
    author.destroy
    assert_raises(ActiveRecord::RecordNotFound) { Post.find(post_id) }
  end

  # Test taggable functionality
  test "should include Taggable concern" do
    assert User.included_modules.include?(Taggable)
  end

  test "should be able to add tags" do
    user = users(:author)
    user.add_tag('ruby-expert')
    assert user.has_tag?('ruby-expert')
  end

  test "should be able to set tag names" do
    user = users(:author)
    user.tag_names = ['ruby', 'rails', 'javascript']
    user.save!
    
    assert_equal ['ruby', 'rails', 'javascript'].sort, user.tag_names.sort
  end

  test "should be able to remove tags" do
    user = users(:author)
    user.add_tag('temporary-tag')
    assert user.has_tag?('temporary-tag')
    
    user.remove_tag('temporary-tag')
    assert_not user.has_tag?('temporary-tag')
  end

  test "should support expertise areas alias" do
    user = users(:author)
    user.expertise_areas = ['ruby', 'testing']
    user.save!
    
    assert_equal ['ruby', 'testing'].sort, user.expertise_areas.sort
    assert_equal user.tag_names, user.expertise_areas
  end

  test "should find users with specific tags" do
    # Assuming fixtures create tagged users
    ruby_users = User.with_tag('ruby')
    assert_includes ruby_users, users(:author)
  end

  test "should find users with any of multiple tags" do
    user = users(:author)
    user.tag_names = ['ruby', 'rails']
    user.save!
    
    users_with_any = User.with_any_tags(['ruby', 'python'])
    assert_includes users_with_any, user
  end

  test "should find users with all specified tags" do
    user = users(:author)
    # Clear existing tags to start fresh
    user.tags.clear
    
    # Add specific tags we'll test for
    user.add_tag('ruby')
    user.add_tag('rails')
    user.add_tag('testing')
    
    users_with_all = User.with_all_tags(['ruby', 'rails'])
    assert_includes users_with_all, user
    
    users_with_all_plus_missing = User.with_all_tags(['ruby', 'rails', 'python'])
    assert_not_includes users_with_all_plus_missing, user
  end

  test "should check if tagged with specific tags" do
    user = users(:author)
    user.tag_names = ['ruby', 'rails']
    user.save!
    
    assert user.tagged_with?(['ruby', 'rails'])
    assert_not user.tagged_with?(['ruby', 'rails', 'python'])
  end

  test "should check if tagged with any of specified tags" do
    user = users(:author)
    user.tag_names = ['ruby', 'rails']
    user.save!
    
    assert user.tagged_with_any?(['ruby', 'python'])
    assert user.tagged_with_any?(['python', 'rails'])
    assert_not user.tagged_with_any?(['python', 'java'])
  end
end
