require 'test_helper'

class Api::V1::TagsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = users(:admin)
    @author = users(:author)
    @tag = tags(:sports)
    @post = posts(:published_post)
  end

  # Public endpoints (no authentication required)
  test "should get index without authentication" do
    get api_v1_tags_url, as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert json_response.key?('tags')
    assert json_response.key?('meta')
    assert json_response['tags'].is_a?(Array)
  end

  test "should paginate tags" do
    # Create many tags with taggings to test pagination
    25.times do |i| 
      tag = Tag.create!(name: "tag#{i}")
      Tagging.create!(tag: tag, taggable: @post)
    end
    
    get api_v1_tags_url(per_page: 10, page: 2), as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert_equal 2, json_response['meta']['current_page']
    assert_equal 10, json_response['meta']['per_page']
    assert json_response['meta']['total_count'] > 20
  end

  test "should search tags" do
    searchable_tag = Tag.create!(name: 'searchable-tag')
    # Add a tagging so it shows up in search (since search joins taggings)
    Tagging.create!(tag: searchable_tag, taggable: @post)
    
    get api_v1_tags_url(search: 'searchable'), as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    tag_names = json_response['tags'].map { |t| t['name'] }
    assert_includes tag_names, 'searchable-tag'
  end

  test "should filter tags by taggable type" do
    # Create a tag that's only used on posts
    post_tag = Tag.create!(name: 'post-only-tag')
    @post.tags << post_tag
    
    get api_v1_tags_url(taggable_type: 'Post'), as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    tag_names = json_response['tags'].map { |t| t['name'] }
    assert_includes tag_names, 'post-only-tag'
  end

  test "should show tag without authentication" do
    get api_v1_tag_url(@tag), as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert_equal @tag.name, json_response['tag']['name']
    assert json_response['tag'].key?('usage_count')
    assert json_response['tag'].key?('posts_count')
  end

  test "should get tag posts without authentication" do
    @tag.posts << @post
    
    get posts_api_v1_tag_url(@tag), as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert json_response.key?('posts')
    assert json_response.key?('tag')
    assert json_response['posts'].any? { |p| p['id'] == @post.id }
  end

  test "should get popular tags without authentication" do
    get popular_api_v1_tags_url, as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert json_response.key?('tags')
    # Should be ordered by popularity (most used first)
    if json_response['tags'].length > 1
      first_count = json_response['tags'][0]['posts_count']
      second_count = json_response['tags'][1]['posts_count']
      assert first_count >= second_count
    end
  end

  test "should limit popular tags" do
    get popular_api_v1_tags_url(limit: 5), as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert json_response['tags'].length <= 5
  end

  test "should search tags with query" do
    Tag.create!(name: 'findable-tag')
    
    get search_api_v1_tags_url(q: 'findable'), as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert json_response.key?('tags')
    assert json_response.key?('query')
    assert_equal 'findable', json_response['query']
    
    tag_names = json_response['tags'].map { |t| t['name'] }
    assert_includes tag_names, 'findable-tag'
  end

  test "should return empty results for blank search" do
    get search_api_v1_tags_url(q: ''), as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert_empty json_response['tags']
  end

  # Authentication required endpoints
  test "should require authentication for create" do
    post api_v1_tags_url, 
         params: { tag: { name: 'New Tag' } }, 
         as: :json
    assert_response :unauthorized
  end

  test "should require admin for create" do
    post api_v1_tags_url,
         params: { tag: { name: 'New Tag' } },
         headers: auth_headers(@author),
         as: :json
    
    assert_response :forbidden
  end

  test "should create tag as admin" do
    post api_v1_tags_url,
         params: { tag: { name: 'New Tag' } },
         headers: auth_headers(@admin),
         as: :json
    
    assert_response :created
    json_response = JSON.parse(response.body)
    assert_equal 'new tag', json_response['tag']['name']  # Tags are normalized to lowercase
  end

  test "should validate tag name presence" do
    post api_v1_tags_url,
         params: { tag: { name: '' } },
         headers: auth_headers(@admin),
         as: :json
    
    assert_response :unprocessable_entity
    json_response = JSON.parse(response.body)
    assert json_response['error']['details'].any? { |msg| msg.include?("Name can't be blank") }
  end

  test "should validate tag name uniqueness" do
    post api_v1_tags_url,
         params: { tag: { name: @tag.name } },
         headers: auth_headers(@admin),
         as: :json
    
    assert_response :unprocessable_entity
    json_response = JSON.parse(response.body)
    assert json_response['error']['details'].any? { |msg| msg.include?('has already been taken') }
  end

  test "should update tag as admin" do
    patch api_v1_tag_url(@tag),
          params: { tag: { name: 'Updated Sports' } },
          headers: auth_headers(@admin),
          as: :json
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert_equal 'updated sports', json_response['tag']['name']  # Tags are normalized to lowercase
  end

  test "should not update tag as non-admin" do
    patch api_v1_tag_url(@tag),
          params: { tag: { name: 'Hacked Name' } },
          headers: auth_headers(@author),
          as: :json
    
    assert_response :forbidden
  end

  test "should not delete tag in use" do
    @tag.posts << @post
    
    delete api_v1_tag_url(@tag),
           headers: auth_headers(@admin),
           as: :json
    
    assert_response :unprocessable_entity
    json_response = JSON.parse(response.body)
    assert json_response['error']['message'].include?('Cannot delete tag that is in use')
  end

  test "should delete unused tag as admin" do
    unused_tag = Tag.create!(name: 'Unused Tag')
    
    delete api_v1_tag_url(unused_tag),
           headers: auth_headers(@admin),
           as: :json
    
    assert_response :success
    assert_not Tag.exists?(unused_tag.id)
  end

  test "should bulk create tags as admin" do
    tag_names = ['bulk-tag-1', 'bulk-tag-2', 'bulk-tag-3']
    
    post bulk_create_api_v1_tags_url,
         params: { tag_names: tag_names },
         headers: auth_headers(@admin),
         as: :json
    
    assert_response :created
    json_response = JSON.parse(response.body)
    
    assert_equal 3, json_response['created'].length
    assert_empty json_response['existing']
    assert_empty json_response['errors']
    
    created_names = json_response['created'].map { |t| t['name'] }
    tag_names.each { |name| assert_includes created_names, name }
  end

  test "should handle existing tags in bulk create" do
    Tag.create!(name: 'existing-tag')
    tag_names = ['existing-tag', 'new-tag']
    
    post bulk_create_api_v1_tags_url,
         params: { tag_names: tag_names },
         headers: auth_headers(@admin),
         as: :json
    
    # Should return 201 when any tags are created, even if some exist
    assert_response :created
    json_response = JSON.parse(response.body)
    
    assert_equal 1, json_response['created'].length
    assert_equal 1, json_response['existing'].length
    assert_equal 'new-tag', json_response['created'][0]['name']
    assert_equal 'existing-tag', json_response['existing'][0]['name']
  end

  test "should require admin for bulk create" do
    post bulk_create_api_v1_tags_url,
         params: { tag_names: ['test-tag'] },
         headers: auth_headers(@author),  # @author is not admin
         as: :json
    
    assert_response :forbidden
  end

  test "should handle empty tag names in bulk create" do
    post bulk_create_api_v1_tags_url,
         params: { tag_names: [] },
         headers: auth_headers(@admin),
         as: :json
    
    assert_response :unprocessable_entity
    json_response = JSON.parse(response.body)
    assert json_response['error']['message'].include?('No tag names provided')
  end

  test "should handle non-existent tag" do
    get api_v1_tag_url(id: 99999), as: :json
    assert_response :not_found
  end

  test "should include posts in tag show response when requested" do
    @tag.posts << @post
    
    get api_v1_tag_url(@tag), as: :json
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert json_response['tag'].key?('posts')
  end

  private

  def auth_headers(user)
    { 'Authorization' => "Bearer #{user.api_token}" }
  end
end