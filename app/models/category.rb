class Category < ApplicationRecord
  # Self-referential associations for nested categories
  belongs_to :parent, class_name: 'Category', optional: true
  has_many :children, class_name: 'Category', foreign_key: 'parent_id', dependent: :destroy
  
  has_many :posts, dependent: :nullify
  
  validates :name, presence: true, uniqueness: { scope: :parent_id }
  validate :cannot_be_parent_of_itself
  
  scope :root_categories, -> { where(parent_id: nil) }
  
  # Get all posts in this category and all subcategories
  def all_posts
    Post.joins(:category).where(categories: { id: subtree_ids })
  end
  
  # Get all category IDs in this category's subtree (including self)
  def subtree_ids
    @subtree_ids ||= self.class.connection.execute(<<~SQL).map { |row| row['id'] }
      WITH RECURSIVE category_tree AS (
        SELECT id, parent_id FROM categories WHERE id = #{id}
        UNION ALL
        SELECT c.id, c.parent_id 
        FROM categories c
        INNER JOIN category_tree ct ON c.parent_id = ct.id
      )
      SELECT id FROM category_tree;
    SQL
  end
  
  # Get breadcrumb trail from root to this category
  def breadcrumbs
    return [self] unless parent
    parent.breadcrumbs + [self]
  end
  
  # Check if this category is a root category
  def root?
    parent_id.nil?
  end
  
  # Check if this category has any children
  def leaf?
    children.empty?
  end
  
  # Get the depth level (root = 0, first level = 1, etc.)
  def depth
    return 0 unless parent
    parent.depth + 1
  end
  
  private
  
  def cannot_be_parent_of_itself
    return unless parent_id
    
    # Check direct self-reference
    if parent_id == id
      errors.add(:parent, "cannot be the category itself")
      return
    end
    
    # Check for circular reference by walking up the parent chain
    current_parent = parent
    while current_parent
      if current_parent.id == id
        errors.add(:parent, "would create a circular reference")
        break
      end
      current_parent = current_parent.parent
    end
  end
end