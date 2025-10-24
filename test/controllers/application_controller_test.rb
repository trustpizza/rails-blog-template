require "test_helper"

class ApplicationControllerTest < ActionDispatch::IntegrationTest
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

  # Test that we can access the controller helper methods
  # We'll test these through the PostsController since ApplicationController is abstract
  
  # Test authentication requirements
  test "should allow public access to index and show" do
    get posts_url
    assert_response :success
    
    get post_url(@published_post)
    assert_response :success
  end

  test "should require authentication for create actions" do
    get new_post_url
    assert_redirected_to new_user_session_path
    
    post posts_url, params: { post: { title: 'Test' } }
    assert_redirected_to new_user_session_path
  end

  # Test role-based authorization through PostsController
  
  # Test require_author_or_above
  test "should block viewers from author actions" do
    sign_in @viewer
    
    get new_post_url
    assert_redirected_to root_path
    assert_match /must be an author or higher/, flash[:alert]
    
    get drafts_posts_url
    assert_redirected_to root_path
    assert_match /must be an author or higher/, flash[:alert]
  end

  test "should allow authors to access author actions" do
    sign_in @author
    
    get new_post_url
    assert_response :success
    
    get drafts_posts_url
    assert_response :success
  end

  test "should allow publishers to access author actions" do
    sign_in @publisher
    
    get new_post_url
    assert_response :success
    
    get drafts_posts_url
    assert_response :success
  end

  test "should allow admins to access author actions" do
    sign_in @admin
    
    get new_post_url
    assert_response :success
    
    get drafts_posts_url
    assert_response :success
  end

  # Test require_publisher_or_above through publish actions
  test "should block authors from publisher actions" do
    sign_in @author
    
    patch publish_post_url(@draft_post)
    assert_redirected_to root_path
    assert_match /must be a publisher or admin/, flash[:alert]
    
    patch unpublish_post_url(@published_post)
    assert_redirected_to root_path
    assert_match /must be a publisher or admin/, flash[:alert]
  end

  test "should allow publishers to access publisher actions" do
    sign_in @publisher
    
    patch publish_post_url(@draft_post)
    assert_redirected_to post_url(@draft_post)
    assert_match /successfully published/, flash[:notice]
  end

  test "should allow admins to access publisher actions" do
    sign_in @admin
    
    patch unpublish_post_url(@published_post)
    assert_redirected_to post_url(@published_post)
    assert_match /successfully unpublished/, flash[:notice]
  end

  # Test can_edit_post? logic through edit actions
  test "should allow author to edit own posts" do
    sign_in @author
    
    get edit_post_url(@published_post) # authored by @author
    assert_response :success
  end

  test "should block author from editing others posts" do
    sign_in @another_author
    
    get edit_post_url(@published_post) # authored by @author
    assert_redirected_to root_path
    assert_match /only edit your own posts/, flash[:alert]
  end

  test "should allow publisher to edit any post" do
    sign_in @publisher
    
    get edit_post_url(@published_post) # authored by @author
    assert_response :success
    
    get edit_post_url(@admin_post) # authored by @admin
    assert_response :success
  end

  test "should allow admin to edit any post" do
    sign_in @admin
    
    get edit_post_url(@published_post) # authored by @author
    assert_response :success
    
    # Create a post by publisher to test cross-role editing
    publisher_post = Post.create!(
      title: 'Publisher Post',
      slug: 'publisher-post',
      author: @publisher,
      published: false
    )
    
    get edit_post_url(publisher_post)
    assert_response :success
  end

  # Test can_publish_posts? logic through parameter filtering
  test "should filter publishing parameters for authors" do
    sign_in @author
    
    post posts_url, params: { 
      post: { 
        title: 'Test Post',
        content: 'Content',
        published: true,
        published_at: Time.current,
        featured: true
      } 
    }

    new_post = Post.last
    assert_equal 'Test Post', new_post.title
    assert_not new_post.published? # Should be filtered out
    assert_not new_post.featured?  # Should be filtered out
    assert_nil new_post.published_at # Should be filtered out
  end

  test "should allow publishing parameters for publishers" do
    sign_in @publisher
    
    publish_time = Time.current
    
    post posts_url, params: { 
      post: { 
        title: 'Publisher Post',
        content: 'Content',
        published: true,
        published_at: publish_time,
        featured: true
      } 
    }

    new_post = Post.last
    assert new_post.published? # Should be allowed
    assert new_post.featured?  # Should be allowed
    assert_not_nil new_post.published_at # Should be allowed
  end

  test "should allow publishing parameters for admins" do
    sign_in @admin
    
    post posts_url, params: { 
      post: { 
        title: 'Admin Post',
        content: 'Content',
        published: true,
        featured: true
      } 
    }

    new_post = Post.last
    assert new_post.published?
    assert new_post.featured?
  end

  # Test authorization edge cases
  test "should handle nil current_user gracefully" do
    # Not signed in - should redirect to login for protected actions
    get new_post_url
    assert_redirected_to new_user_session_path
    
    post posts_url, params: { post: { title: 'Test' } }
    assert_redirected_to new_user_session_path
  end

  test "should handle user role changes" do
    # Start as author
    sign_in @author
    get new_post_url
    assert_response :success
    
    # Simulate role downgrade (would require logout/login in real app)
    @author.update!(role: 'viewer')
    
    get new_post_url
    assert_redirected_to root_path
    assert_match /must be an author or higher/, flash[:alert]
  end

  # Test Devise parameter sanitization
  test "should configure permitted devise parameters" do
    # This would typically be tested through actual registration
    # but we can verify the configuration exists
    
    # Test user registration with role (if registration is enabled)
    # This depends on your Devise configuration
    
    # For now, just verify the method exists and doesn't crash
    controller = ApplicationController.new
    assert_respond_to controller, :configure_permitted_parameters, "Should respond to configure_permitted_parameters"
  end

  # Test method accessibility
  test "authorization helper methods should be accessible to subclasses" do
    # These are tested implicitly through PostsController tests,
    # but we can verify they exist
    
    controller = ApplicationController.new
    
    # Mock current_user for testing
    def controller.current_user
      User.new(role: 'admin')
    end
    
    post = Post.new(author: User.new)
    
    assert_respond_to controller, :require_author_or_above
    assert_respond_to controller, :require_publisher_or_above
    assert_respond_to controller, :require_admin
    assert_respond_to controller, :can_edit_post?
    assert_respond_to controller, :can_publish_posts?
    
    # Test the logic
    assert controller.can_edit_post?(post), "Admin should be able to edit any post"
    assert controller.can_publish_posts?, "Admin should be able to publish posts"
  end

  # Test different role combinations
  test "should handle all role permission combinations correctly" do
    test_cases = [
      { user: @viewer, can_author: false, can_publish: false, can_admin: false },
      { user: @author, can_author: true, can_publish: false, can_admin: false },
      { user: @publisher, can_author: true, can_publish: true, can_admin: false },
      { user: @admin, can_author: true, can_publish: true, can_admin: true }
    ]
    
    test_cases.each do |test_case|
      sign_out :user if user_signed_in?
      sign_in test_case[:user]
      
      # Test author-level access
      get new_post_url
      if test_case[:can_author]
        assert_response :success, "#{test_case[:user].role} should access author actions"
      else
        assert_redirected_to root_path, "#{test_case[:user].role} should not access author actions"
      end
      
      # Test publisher-level access
      test_post = @draft_post
      patch publish_post_url(test_post)
      if test_case[:can_publish]
        assert_redirected_to post_url(test_post), "#{test_case[:user].role} should access publisher actions"
      else
        assert_redirected_to root_path, "#{test_case[:user].role} should not access publisher actions"
      end
    end
  end

  # Test cross-user post editing permissions
  test "should enforce post ownership correctly" do
    # Author can edit own post
    sign_in @author
    get edit_post_url(@published_post) # @author's post
    assert_response :success
    
    # Author cannot edit other's post
    get edit_post_url(@admin_post) # @admin's post
    assert_redirected_to root_path
    
    # Publisher can edit anyone's post
    sign_in @publisher
    get edit_post_url(@published_post) # @author's post
    assert_response :success
    
    get edit_post_url(@admin_post) # @admin's post
    assert_response :success
    
    # Admin can edit anyone's post
    sign_in @admin
    get edit_post_url(@published_post) # @author's post
    assert_response :success
  end
end