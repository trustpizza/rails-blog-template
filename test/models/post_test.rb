require "test_helper"

class PostTest < ActiveSupport::TestCase
  test "should have valid fixture posts" do
    assert posts(:published_post).valid?
    assert posts(:draft_post).valid?
    assert posts(:featured_post).valid?
    assert posts(:admin_post).valid?
  end

  test "should require title" do
    post = Post.new(author: users(:author), content: 'Some content')
    assert_not post.valid?
    assert_includes post.errors[:title], "can't be blank"
  end

  test "should require slug" do
    post = Post.new(title: 'Test Post', author: users(:author), content: 'Some content')
    # Slug should be auto-generated, but let's test manual assignment
    post.slug = nil
    assert_not post.valid?
    assert_includes post.errors[:slug], "can't be blank"
  end

  test "should require unique slug" do
    existing_post = posts(:published_post)
    post = Post.new(title: 'Another Post', slug: existing_post.slug, author: users(:author))
    assert_not post.valid?
    assert_includes post.errors[:slug], "has already been taken"
  end

  test "should require author" do
    post = Post.new(title: 'Test Post', content: 'Some content')
    assert_not post.valid?
    assert_includes post.errors[:author], "must exist"
  end

  test "should generate slug from title on create" do
    post = Post.new(title: 'My Amazing Blog Post', author: users(:author))
    post.save!
    assert_equal 'my-amazing-blog-post', post.slug
  end

  test "should not regenerate slug on update" do
    post = posts(:published_post)
    original_slug = post.slug
    post.update!(title: 'New Title')
    assert_equal original_slug, post.slug
  end

  # Test associations
  test "should belong to author" do
    post = posts(:published_post)
    assert_equal users(:author), post.author
  end

  test "should optionally belong to category" do
    post = posts(:published_post)
    assert_equal categories(:programming), post.category
    
    # Should allow nil category
    post.category = nil
    assert post.valid?
  end

  test "should include Taggable concern" do
    assert Post.included_modules.include?(Taggable)
  end

  # Test scopes
  test "published scope should return only published posts" do
    published_posts = Post.published
    
    assert_includes published_posts, posts(:published_post)
    assert_includes published_posts, posts(:featured_post)
    assert_includes published_posts, posts(:admin_post)
    assert_not_includes published_posts, posts(:draft_post)
    assert_not_includes published_posts, posts(:future_post) # future dated
  end

  test "drafts scope should return only unpublished posts" do
    draft_posts = Post.drafts
    
    assert_includes draft_posts, posts(:draft_post)
    assert_not_includes draft_posts, posts(:published_post)
    assert_not_includes draft_posts, posts(:featured_post)
  end

  test "in_category_tree scope should find posts in category subtree" do
    sports_category = categories(:sports)
    posts_in_sports_tree = Post.in_category_tree(sports_category)
    
    assert_includes posts_in_sports_tree, posts(:draft_post) # directly in sports
    assert_includes posts_in_sports_tree, posts(:admin_post) # in nfl (subcategory)
  end

  # Test publishing methods
  test "should publish post" do
    post = posts(:draft_post)
    assert_not post.published?
    assert_nil post.published_at
    
    post.publish!
    assert post.published?
    assert_not_nil post.published_at
    assert post.published_at <= Time.current
  end

  test "should unpublish post" do
    post = posts(:published_post)
    assert post.published?
    assert_not_nil post.published_at
    
    post.unpublish!
    assert_not post.published?
    assert_nil post.published_at
  end

  # Test category methods
  test "should get category breadcrumbs" do
    post = posts(:admin_post) # in nfl category
    breadcrumbs = post.category_breadcrumbs
    
    assert_equal 3, breadcrumbs.length
    assert_equal categories(:sports), breadcrumbs[0]
    assert_equal categories(:football), breadcrumbs[1]
    assert_equal categories(:nfl), breadcrumbs[2]
  end

  test "should return empty array for category breadcrumbs when no category" do
    post = posts(:published_post)
    post.category = nil
    post.save!
    
    assert_equal [], post.category_breadcrumbs
  end

  test "should check if post is in category tree" do
    post = posts(:admin_post) # in nfl category
    
    assert post.in_category_tree?(categories(:sports)) # parent
    assert post.in_category_tree?(categories(:football)) # parent
    assert post.in_category_tree?(categories(:nfl)) # direct category
    assert_not post.in_category_tree?(categories(:technology)) # unrelated
  end

  test "should return false for in_category_tree when post has no category" do
    post = posts(:published_post)
    post.category = nil
    post.save!
    
    assert_not post.in_category_tree?(categories(:sports))
  end

  test "should return false for in_category_tree when target category is nil" do
    post = posts(:admin_post)
    assert_not post.in_category_tree?(nil)
  end

  # Test tagging functionality (inherited from Taggable)
  test "should add tags to post" do
    post = posts(:published_post)
    post.add_tag('testing')
    assert post.has_tag?('testing')
  end

  test "should set tag names" do
    post = posts(:draft_post)
    post.tag_names = ['ruby', 'tutorial', 'beginner']
    post.save!
    
    assert_equal ['ruby', 'tutorial', 'beginner'].sort, post.tag_names.sort
  end

  test "should find posts with specific tags" do
    post = posts(:published_post)
    post.tag_names = ['ruby', 'programming']
    post.save!
    
    ruby_posts = Post.with_tag('ruby')
    assert_includes ruby_posts, post
  end

  test "should find posts with any of multiple tags" do
    post = posts(:published_post)
    post.tag_names = ['ruby', 'rails']
    post.save!
    
    posts_with_any = Post.with_any_tags(['ruby', 'python'])
    assert_includes posts_with_any, post
  end

  test "should find posts with all specified tags" do
    post = posts(:published_post)
    post.tag_names = ['ruby', 'rails', 'tutorial']
    post.save!
    
    posts_with_all = Post.with_all_tags(['ruby', 'rails'])
    assert_includes posts_with_all, post
    
    posts_with_all_plus_missing = Post.with_all_tags(['ruby', 'rails', 'python'])
    assert_not_includes posts_with_all_plus_missing, post
  end

  # Test rich text content
  test "should have rich text content" do
    post = posts(:published_post)
    assert_respond_to post, :content
    # Rich text content should be accessible
    post.content = "This is <strong>rich</strong> content"
    assert_includes post.content.to_s, "rich"
  end

  # Test default values
  test "should default published to false" do
    post = Post.new(title: 'Test', author: users(:author))
    assert_equal false, post.published
  end

  test "should default featured to false" do
    post = Post.new(title: 'Test', author: users(:author))
    assert_equal false, post.featured
  end

  # Test validations with edge cases
  test "should handle very long titles" do
    long_title = 'a' * 1000
    post = Post.new(title: long_title, author: users(:author))
    # Assuming no explicit length validation, should be valid
    # Add length validation to model if needed
    assert post.valid?
  end

  test "should handle special characters in title for slug generation" do
    post = Post.new(title: 'My Post: With Special & Characters!', author: users(:author))
    post.save!
    assert_equal 'my-post-with-special-characters', post.slug
  end

  # Test publishing edge cases
  test "should handle publishing with future date" do
    post = posts(:draft_post)
    future_time = 1.day.from_now
    
    post.update!(published: true, published_at: future_time)
    
    # Should not appear in published scope if future dated
    assert_not Post.published.include?(post)
  end

  test "should appear in published scope when published_at is in past" do
    post = posts(:draft_post)
    past_time = 1.day.ago
    
    post.update!(published: true, published_at: past_time)
    
    assert Post.published.include?(post)
  end
end
