require "test_helper"

class PostsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  def setup
    @admin = users(:admin)
    @author = users(:author)
    @another_author = users(:another_author)
    @publisher = users(:publisher)
    @viewer = users(:viewer)
    
    @published_post = posts(:published_post)
    @draft_post = posts(:draft_post)
    @admin_post = posts(:admin_post)
  end

  # Test index action
  test "should get index for everyone" do
    get posts_url
    assert_response :success
    assert_not_nil assigns(:posts)
  end

  test "should get index when signed in" do
    sign_in @author
    get posts_url
    assert_response :success
  end

  test "should only show published posts in index for non-authors" do
    get posts_url
    assert_response :success
    
    # Should include published posts
    assert_select "h2", text: @published_post.title
    
    # Should not include draft posts for public
    assert_select "h2", { text: @draft_post.title, count: 0 }
  end

  test "should filter by category" do
    category = categories(:programming)
    get posts_url(category_id: category.id)
    assert_response :success
    assert_equal category, assigns(:category)
  end

  test "should filter by tag" do
    get posts_url(tag: 'ruby')
    assert_response :success
    assert_equal 'ruby', assigns(:current_tag)
  end

  test "should search posts" do
    get posts_url(search: 'published')
    assert_response :success
  end

  # Test show action
  test "should show published post to everyone" do
    get post_url(@published_post)
    assert_response :success
    assert_select "h1", text: @published_post.title
  end

  test "should not show draft post to non-authors" do
    get post_url(@draft_post)
    assert_redirected_to root_path
    assert_match /not found/, flash[:alert]
  end

  test "should show draft post to author" do
    sign_in @author
    get post_url(@draft_post)
    assert_response :success
  end

  test "should show any post to admin" do
    sign_in @admin
    get post_url(@draft_post)
    assert_response :success
  end

  test "should show any post to publisher" do
    sign_in @publisher
    get post_url(@draft_post)
    assert_response :success
  end

  # Test drafts action
  test "should require authentication for drafts" do
    get drafts_posts_url
    assert_redirected_to new_user_session_path
  end

  test "should require author or above for drafts" do
    sign_in @viewer
    get drafts_posts_url
    assert_redirected_to root_path
    assert_match /must be an author/, flash[:alert]
  end

  test "should show author's own drafts" do
    sign_in @author
    get drafts_posts_url
    assert_response :success
    assert_includes assigns(:posts), @draft_post
  end

  test "should show all drafts to admin" do
    sign_in @admin
    get drafts_posts_url
    assert_response :success
    # Should include drafts from all authors
  end

  # Test new action
  test "should require authentication for new" do
    get new_post_url
    assert_redirected_to new_user_session_path
  end

  test "should require author or above for new" do
    sign_in @viewer
    get new_post_url
    assert_redirected_to root_path
    assert_match /must be an author/, flash[:alert]
  end

  test "should get new for author" do
    sign_in @author
    get new_post_url
    assert_response :success
    assert_not_nil assigns(:post)
    assert_not_nil assigns(:categories)
  end

  test "should get new for publisher" do
    sign_in @publisher
    get new_post_url
    assert_response :success
  end

  test "should get new for admin" do
    sign_in @admin
    get new_post_url
    assert_response :success
  end

  # Test edit action
  test "should require authentication for edit" do
    get edit_post_url(@published_post)
    assert_redirected_to new_user_session_path
  end

  test "should allow author to edit own post" do
    sign_in @author
    get edit_post_url(@published_post)
    assert_response :success
  end

  test "should not allow author to edit other's post" do
    sign_in @another_author
    get edit_post_url(@published_post) # authored by @author
    assert_redirected_to root_path
    assert_match /only edit your own posts/, flash[:alert]
  end

  test "should allow publisher to edit any post" do
    sign_in @publisher
    get edit_post_url(@published_post)
    assert_response :success
  end

  test "should allow admin to edit any post" do
    sign_in @admin
    get edit_post_url(@published_post)
    assert_response :success
  end

  # Test create action
  test "should require authentication for create" do
    post posts_url, params: { post: { title: 'Test Post' } }
    assert_redirected_to new_user_session_path
  end

  test "should create post for author" do
    sign_in @author
    
    assert_difference('Post.count') do
      post posts_url, params: { 
        post: { 
          title: 'New Test Post',
          content: 'Test content',
          category_id: categories(:programming).id,
          tag_names: ['test', 'ruby']
        } 
      }
    end

    new_post = Post.last
    assert_equal @author, new_post.author
    assert_equal 'New Test Post', new_post.title
    assert_equal 'new-test-post', new_post.slug
    assert_redirected_to post_url(new_post)
  end

  test "should not allow author to publish directly" do
    sign_in @author
    
    post posts_url, params: { 
      post: { 
        title: 'Test Post',
        content: 'Test content',
        published: true
      } 
    }

    new_post = Post.last
    assert_not new_post.published?
  end

  test "should allow publisher to publish directly" do
    sign_in @publisher
    
    post posts_url, params: { 
      post: { 
        title: 'Published Post',
        content: 'Test content',
        published: true,
        published_at: Time.current
      } 
    }

    new_post = Post.last
    assert new_post.published?
  end

  test "should handle validation errors in create" do
    sign_in @author
    
    assert_no_difference('Post.count') do
      post posts_url, params: { post: { content: 'No title' } }
    end
    
    assert_response :unprocessable_entity
    assert_select '.error-messages'
  end

  # Test update action
  test "should update own post as author" do
    sign_in @author
    
    patch post_url(@published_post), params: { 
      post: { title: 'Updated Title' } 
    }
    
    @published_post.reload
    assert_equal 'Updated Title', @published_post.title
    assert_redirected_to post_url(@published_post)
  end

  test "should not allow author to update other's post" do
    sign_in @another_author
    
    patch post_url(@published_post), params: { 
      post: { title: 'Hacked Title' } 
    }
    
    assert_redirected_to root_path
  end

  test "should allow publisher to update any post" do
    sign_in @publisher
    
    patch post_url(@published_post), params: { 
      post: { title: 'Publisher Updated' } 
    }
    
    @published_post.reload
    assert_equal 'Publisher Updated', @published_post.title
  end

  test "should handle validation errors in update" do
    sign_in @author
    
    patch post_url(@published_post), params: { 
      post: { title: '' } 
    }
    
    assert_response :unprocessable_entity
  end

  # Test destroy action
  test "should allow author to destroy own post" do
    sign_in @author
    
    assert_difference('Post.count', -1) do
      delete post_url(@published_post)
    end
    
    assert_redirected_to posts_url
  end

  test "should not allow author to destroy other's post" do
    sign_in @another_author
    
    assert_no_difference('Post.count') do
      delete post_url(@published_post)
    end
    
    assert_redirected_to root_path
  end

  test "should allow admin to destroy any post" do
    sign_in @admin
    
    assert_difference('Post.count', -1) do
      delete post_url(@published_post)
    end
  end

  # Test publish action
  test "should require publisher or above for publish" do
    sign_in @author
    
    patch publish_post_url(@draft_post)
    assert_redirected_to root_path
    assert_match /must be a publisher/, flash[:alert]
  end

  test "should allow publisher to publish post" do
    sign_in @publisher
    
    patch publish_post_url(@draft_post)
    
    @draft_post.reload
    assert @draft_post.published?
    assert_redirected_to post_url(@draft_post)
    assert_match /successfully published/, flash[:notice]
  end

  test "should allow admin to publish post" do
    sign_in @admin
    
    patch publish_post_url(@draft_post)
    
    @draft_post.reload
    assert @draft_post.published?
  end

  # Test unpublish action
  test "should allow publisher to unpublish post" do
    sign_in @publisher
    
    patch unpublish_post_url(@published_post)
    
    @published_post.reload
    assert_not @published_post.published?
    assert_nil @published_post.published_at
    assert_redirected_to post_url(@published_post)
  end

  test "should allow admin to unpublish post" do
    sign_in @admin
    
    patch unpublish_post_url(@published_post)
    
    @published_post.reload
    assert_not @published_post.published?
  end

  # Test toggle_live action
  test "should toggle publish status" do
    sign_in @publisher
    
    # Unpublish a published post
    patch toggle_live_post_url(@published_post)
    @published_post.reload
    assert_not @published_post.published?
    
    # Publish it again
    patch toggle_live_post_url(@published_post)
    @published_post.reload
    assert @published_post.published?
  end

  # Test parameter filtering
  test "should filter parameters correctly for author" do
    sign_in @author
    
    post posts_url, params: { 
      post: { 
        title: 'Test',
        content: 'Content',
        published: true,
        featured: true
      } 
    }

    new_post = Post.last
    assert_not new_post.published? # Should be filtered out
    assert_not new_post.featured?  # Should be filtered out
  end

  test "should allow publishing parameters for publisher" do
    sign_in @publisher
    
    post posts_url, params: { 
      post: { 
        title: 'Test',
        content: 'Content',
        published: true,
        featured: true
      } 
    }

    new_post = Post.last
    assert new_post.published? # Should be allowed
    assert new_post.featured?  # Should be allowed
  end

  # Test tag handling
  test "should handle tag_names parameter" do
    sign_in @author
    
    post posts_url, params: { 
      post: { 
        title: 'Tagged Post',
        content: 'Content',
        tag_names: ['ruby', 'testing', 'tutorial']
      } 
    }

    new_post = Post.last
    assert_equal ['ruby', 'testing', 'tutorial'].sort, new_post.tag_names.sort
  end

  # Test error handling
  test "should handle non-existent post gracefully" do
    sign_in @admin
    
    assert_raises(ActiveRecord::RecordNotFound) do
      get post_url(id: 99999)
    end
  end

  test "should handle non-existent category in filter gracefully" do
    assert_raises(ActiveRecord::RecordNotFound) do
      get posts_url(category_id: 99999)
    end
  end
end