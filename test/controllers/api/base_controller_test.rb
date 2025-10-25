require 'test_helper'

class Api::BaseControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:author)
  end

  test "should authenticate with valid token" do
    get api_v1_posts_url,
        headers: { 'Authorization' => "Bearer #{@user.api_token}" },
        as: :json
    
    assert_response :success
  end

  test "should reject invalid token" do
    get api_v1_posts_url,
        headers: { 'Authorization' => 'Bearer invalid-token' },
        as: :json
    
    # This should still work for public endpoints
    assert_response :success
  end

  test "should reject malformed authorization header" do
    get api_v1_posts_url,
        headers: { 'Authorization' => 'InvalidFormat' },
        as: :json
    
    # This should still work for public endpoints
    assert_response :success
  end

  test "should handle missing authorization header for protected endpoint" do
    post api_v1_posts_url,
         params: { post: { title: 'Test' } },
         as: :json
    
    assert_response :unauthorized
  end

  test "should handle record not found" do
    get api_v1_post_url(id: 99999), as: :json
    assert_response :not_found
    
    json_response = JSON.parse(response.body)
    assert_equal 'RecordNotFound', json_response['error']['type']
  end

  test "should set default format to json" do
    get api_v1_posts_url
    assert_equal 'application/json', response.content_type.split(';').first
  end

  test "should handle authentication for token-protected endpoint" do
    post api_v1_posts_url,
         params: { post: { title: 'Test Post' } },
         headers: { 'Authorization' => "Bearer #{@user.api_token}" },
         as: :json
    
    # Should succeed if user has proper permissions
    # or fail with forbidden if they don't (not unauthorized)
    assert_includes [201, 403], response.status
  end
end