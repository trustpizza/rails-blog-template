require 'test_helper'

class Api::V1::CategoriesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = users(:admin)
    @author = users(:author)
    @root_category = categories(:sports)
    @child_category = categories(:football)
    @grandchild_category = categories(:nfl)
  end

  # Public endpoints (no authentication required)
  test "should get index without authentication" do
    get api_v1_categories_url, as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert json_response.key?('categories')
    assert json_response['categories'].is_a?(Array)
  end

  test "should show category without authentication" do
    get api_v1_category_url(@root_category), as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert_equal @root_category.name, json_response['category']['name']
    assert json_response['category'].key?('breadcrumbs')
    assert json_response['category'].key?('posts_count')
  end

  test "should get category tree without authentication" do
    get tree_api_v1_categories_url, as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert json_response.key?('categories')
    
    # Find root category in response
    root_cat = json_response['categories'].find { |cat| cat['id'] == @root_category.id }
    assert root_cat.present?
    assert root_cat['children'].is_a?(Array)
    assert root_cat['children'].any? { |child| child['id'] == @child_category.id }
  end

  test "should get category posts without authentication" do
    # Create a published post in the category
    post = Post.create!(
      title: 'Test Post',
      content: 'Content',
      category: @grandchild_category,
      author: @author,
      published: true,
      published_at: Time.current
    )
    
    get posts_api_v1_category_url(@grandchild_category), as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert json_response.key?('posts')
    assert json_response.key?('category')
    assert json_response['posts'].any? { |p| p['id'] == post.id }
  end

  test "should include breadcrumbs in category response" do
    get api_v1_category_url(@grandchild_category), as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    breadcrumbs = json_response['category']['breadcrumbs']
    
    assert_equal 3, breadcrumbs.length
    assert_equal @root_category.name, breadcrumbs[0]['name']
    assert_equal @child_category.name, breadcrumbs[1]['name']
    assert_equal @grandchild_category.name, breadcrumbs[2]['name']
  end

  test "should include category hierarchy metadata" do
    get api_v1_category_url(@child_category), as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    category = json_response['category']
    
    assert_equal 1, category['depth']
    assert_equal false, category['is_leaf']
    assert category['children_count'] > 0
  end

  # Authentication required endpoints
  test "should require authentication for create" do
    post api_v1_categories_url, 
         params: { category: { name: 'New Category' } }, 
         as: :json
    assert_response :unauthorized
  end

  test "should require admin for create" do
    post api_v1_categories_url,
         params: { category: { name: 'New Category' } },
         headers: auth_headers(@author),
         as: :json
    
    assert_response :forbidden
  end

  test "should create category as admin" do
    post api_v1_categories_url,
         params: { category: { name: 'New Category', parent_id: @root_category.id } },
         headers: auth_headers(@admin),
         as: :json
    
    assert_response :created
    json_response = JSON.parse(response.body)
    assert_equal 'New Category', json_response['category']['name']
    assert_equal @root_category.id, json_response['category']['parent_id']
  end

  test "should validate category name presence" do
    post api_v1_categories_url,
         params: { category: { name: '' } },
         headers: auth_headers(@admin),
         as: :json
    
    assert_response :unprocessable_entity
    json_response = JSON.parse(response.body)
    assert json_response['error']['details'].any? { |msg| msg.include?("Name can't be blank") }
  end

  test "should update category as admin" do
    patch api_v1_category_url(@child_category),
          params: { category: { name: 'Updated Football' } },
          headers: auth_headers(@admin),
          as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert_equal 'Updated Football', json_response['category']['name']
  end

  test "should not update category as non-admin" do
    patch api_v1_category_url(@child_category),
          params: { category: { name: 'Hacked Name' } },
          headers: auth_headers(@author),
          as: :json
    
    assert_response :forbidden
  end

  test "should not delete category with posts" do
    # Create a post in the category
    Post.create!(
      title: 'Test Post',
      content: 'Content',
      category: @grandchild_category,
      author: @author
    )
    
    delete api_v1_category_url(@grandchild_category),
           headers: auth_headers(@admin),
           as: :json
    
    assert_response :unprocessable_entity
    json_response = JSON.parse(response.body)
    assert json_response['error']['message'].include?('Cannot delete category with posts')
  end

  test "should delete empty category as admin" do
    empty_category = Category.create!(name: 'Empty Category', parent: @root_category)
    
    delete api_v1_category_url(empty_category),
           headers: auth_headers(@admin),
           as: :json
    
    assert_response :success
    assert_not Category.exists?(empty_category.id)
  end

  test "should handle non-existent category" do
    get api_v1_category_url(id: 99999), as: :json
    assert_response :not_found
  end

  private

  def auth_headers(user)
    { 'Authorization' => "Bearer #{user.api_token}" }
  end
end