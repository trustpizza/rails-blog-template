require 'test_helper'

class Api::V1::PostsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = users(:admin)
    @publisher = users(:publisher)
    @author = users(:author)
    @category = categories(:technology)
    @published_post = posts(:published_post)
    @draft_post = posts(:draft_post)
  end

  # Public endpoints (no authentication required)
  test "should get index without authentication" do
    get api_v1_posts_url, as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert json_response.key?('posts')
    assert json_response.key?('meta')
    assert json_response['posts'].all? { |post| post['published'] }
  end

  test "should show published post without authentication" do
    get api_v1_post_url(@published_post), as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert_equal @published_post.title, json_response['post']['title']
    assert json_response['post']['content'].present? || json_response['post']['content'] == ""
  end

  test "should not show draft post without authentication" do
    get api_v1_post_url(@draft_post), as: :json
    assert_response :not_found
  end

  test "should filter posts by category" do
    get api_v1_posts_url(category_id: @category.id), as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    json_response['posts'].each do |post|
      # Should be in the category subtree
      assert @category.subtree_ids.include?(post['category']['id'])
    end
  end

  test "should search posts" do
    get api_v1_posts_url(search: @published_post.title.split.first), as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert json_response['posts'].any? { |post| post['id'] == @published_post.id }
  end

  # Authentication required endpoints
  test "should require authentication for create" do
    post api_v1_posts_url, params: { post: { title: 'Test Post' } }, as: :json
    assert_response :unauthorized
  end

  test "should create post as author" do
    post api_v1_posts_url, 
         params: { post: { title: 'New Post', content: 'Content', category_id: @category.id } },
         headers: auth_headers(@author),
         as: :json
    
    assert_response :created
    json_response = JSON.parse(response.body)
    assert_equal 'New Post', json_response['post']['title']
    assert_equal @author.id, json_response['post']['author']['id']
  end

  test "should not create post without author permission" do
    # Use an existing user with viewer role from fixtures
    viewer = users(:viewer)
    
    post api_v1_posts_url,
         params: { post: { title: 'New Post', content: 'Content' } },
         headers: auth_headers(viewer),
         as: :json
    
    assert_response :forbidden
  end

  test "should update own post as author" do
    author_post = @author.posts.create!(title: 'Author Post', content: 'Content', category: @category)
    
    patch api_v1_post_url(author_post),
          params: { post: { title: 'Updated Title' } },
          headers: auth_headers(@author),
          as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert_equal 'Updated Title', json_response['post']['title']
  end

  test "should not update other authors post" do
    other_author = User.create!(email: 'other2@example.com', password: 'password', role: 'author')
    other_author.send(:generate_api_token)  # Call private method using send
    other_post = other_author.posts.create!(title: 'Other Post', content: 'Content', category: @category)
    
    patch api_v1_post_url(other_post),
          params: { post: { title: 'Hacked Title' } },
          headers: auth_headers(@author),
          as: :json
    
    assert_response :forbidden
  end

  test "should allow publisher to update any post" do
    patch api_v1_post_url(@draft_post),
          params: { post: { title: 'Publisher Updated' } },
          headers: auth_headers(@publisher),
          as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert_equal 'Publisher Updated', json_response['post']['title']
  end

  test "should allow admin to update any post" do
    patch api_v1_post_url(@draft_post),
          params: { post: { title: 'Admin Updated' } },
          headers: auth_headers(@admin),
          as: :json
    
    assert_response :success
  end

  test "should publish post as publisher" do
    patch publish_api_v1_post_url(@draft_post),
          headers: auth_headers(@publisher),
          as: :json
    
    assert_response :success
    @draft_post.reload
    assert @draft_post.published?
  end

  test "should not publish post as author" do
    patch publish_api_v1_post_url(@draft_post),
          headers: auth_headers(@author),
          as: :json
    
    assert_response :forbidden
  end

  test "should unpublish post as publisher" do
    patch unpublish_api_v1_post_url(@published_post),
          headers: auth_headers(@publisher),
          as: :json
    
    assert_response :success
    @published_post.reload
    assert_not @published_post.published?
  end

  test "should get drafts as author" do
    get drafts_api_v1_posts_url,
        headers: auth_headers(@author),
        as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    json_response['drafts'].each do |post|
      assert_not post['published']
    end
  end

  test "should delete own post as author" do
    author_post = @author.posts.create!(title: 'To Delete', content: 'Content', category: @category)
    
    delete api_v1_post_url(author_post),
           headers: auth_headers(@author),
           as: :json
    
    assert_response :success
    assert_not Post.exists?(author_post.id)
  end

  test "should include tags in post response" do
    tag = Tag.create!(name: 'test-tag')
    @published_post.tags << tag
    
    get api_v1_post_url(@published_post), as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    tag_names = json_response['post']['tags'].map { |t| t['name'] }
    assert_includes tag_names, 'test-tag'
  end

  private

  def auth_headers(user)
    { 'Authorization' => "Bearer #{user.api_token}" }
  end
end