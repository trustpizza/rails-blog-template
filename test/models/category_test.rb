require "test_helper"

class CategoryTest < ActiveSupport::TestCase
  test "should have valid fixture categories" do
    assert categories(:sports).valid?
    assert categories(:technology).valid?
    assert categories(:programming).valid?
    assert categories(:football).valid?
    assert categories(:nfl).valid?
  end

  test "should require name" do
    category = Category.new(slug: 'test-category')
    assert_not category.valid?
    assert_includes category.errors[:name], "can't be blank"
  end

  test "should require unique name within same parent scope" do
    parent = categories(:sports)
    
    # Should allow same name in different parents
    category1 = Category.new(name: 'Testing', parent: parent)
    assert category1.valid?
    
    # Should not allow same name in same parent
    category2 = Category.new(name: 'Testing', parent: parent)
    category1.save!
    assert_not category2.valid?
    assert_includes category2.errors[:name], "has already been taken"
  end

  test "should allow same name in different parents" do
    sports_category = Category.new(name: 'Advanced', parent: categories(:sports))
    tech_category = Category.new(name: 'Advanced', parent: categories(:technology))
    
    assert sports_category.valid?
    assert tech_category.valid?
  end

  # Test parent-child relationships
  test "should belong to parent category" do
    child = categories(:football)
    parent = categories(:sports)
    assert_equal parent, child.parent
  end

  test "should have many children categories" do
    parent = categories(:sports)
    assert_includes parent.children, categories(:football)
  end

  test "should destroy children when parent is destroyed" do
    parent = categories(:sports)
    child = categories(:football)
    grandchild = categories(:nfl)
    
    assert_not_nil Category.find_by(id: child.id)
    assert_not_nil Category.find_by(id: grandchild.id)
    
    parent.destroy
    
    assert_nil Category.find_by(id: child.id)
    assert_nil Category.find_by(id: grandchild.id)
  end

  test "should have many posts" do
    category = categories(:programming)
    assert_includes category.posts, posts(:published_post)
  end

  # Test root categories scope
  test "should find root categories" do
    roots = Category.root_categories
    assert_includes roots, categories(:sports)
    assert_includes roots, categories(:technology)
    assert_not_includes roots, categories(:programming)
    assert_not_includes roots, categories(:football)
  end

  # Test helper methods
  test "should identify root categories" do
    assert categories(:sports).root?
    assert categories(:technology).root?
    assert_not categories(:programming).root?
    assert_not categories(:football).root?
  end

  test "should identify leaf categories" do
    # Assuming nfl and ruby have no children
    assert categories(:nfl).leaf?
    assert categories(:ruby).leaf?
    assert_not categories(:sports).leaf?
    assert_not categories(:football).leaf?
  end

  test "should calculate depth correctly" do
    assert_equal 0, categories(:sports).depth
    assert_equal 1, categories(:football).depth
    assert_equal 2, categories(:nfl).depth
    assert_equal 1, categories(:programming).depth
    assert_equal 2, categories(:ruby).depth
  end

  test "should generate breadcrumbs" do
    nfl = categories(:nfl)
    breadcrumbs = nfl.breadcrumbs
    
    assert_equal 3, breadcrumbs.length
    assert_equal categories(:sports), breadcrumbs[0]
    assert_equal categories(:football), breadcrumbs[1]
    assert_equal categories(:nfl), breadcrumbs[2]
  end

  test "should generate breadcrumbs for root category" do
    sports = categories(:sports)
    breadcrumbs = sports.breadcrumbs
    
    assert_equal 1, breadcrumbs.length
    assert_equal categories(:sports), breadcrumbs[0]
  end

  # Test subtree functionality
  test "should get subtree ids" do
    sports = categories(:sports)
    subtree_ids = sports.subtree_ids
    
    assert_includes subtree_ids, sports.id
    assert_includes subtree_ids, categories(:football).id
    assert_includes subtree_ids, categories(:nfl).id
  end

  test "should get all posts in category tree" do
    sports = categories(:sports)
    all_posts = sports.all_posts
    
    # Should include posts in subcategories
    assert_includes all_posts, posts(:draft_post) # in sports
    assert_includes all_posts, posts(:admin_post) # in nfl (subcategory of sports)
  end

  # Test circular reference prevention
  test "should prevent direct self-reference" do
    category = categories(:sports)
    category.parent = category
    
    assert_not category.valid?
    assert_includes category.errors[:parent], "cannot be the category itself"
  end

  test "should prevent circular reference in chain" do
    sports = categories(:sports)
    football = categories(:football)
    
    # Try to make sports a child of football (which is already child of sports)
    sports.parent = football
    
    assert_not sports.valid?
    assert_includes sports.errors[:parent], "would create a circular reference"
  end

  test "should prevent deeper circular reference" do
    sports = categories(:sports)
    nfl = categories(:nfl)
    
    # Try to make sports a child of nfl (grandchild)
    sports.parent = nfl
    
    assert_not sports.valid?
    assert_includes sports.errors[:parent], "would create a circular reference"
  end

  test "should allow valid parent assignment" do
    new_category = Category.new(name: 'College Football', parent: categories(:football))
    assert new_category.valid?
  end

  test "should allow changing parent to valid parent" do
    ruby = categories(:ruby)
    sports = categories(:sports)
    
    ruby.parent = sports
    assert ruby.valid?
  end

  test "should allow setting parent to nil" do
    programming = categories(:programming)
    programming.parent = nil
    assert programming.valid?
  end
end
