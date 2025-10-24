class Post < ApplicationRecord
  belongs_to :author, class_name: "User", optional: false
  belongs_to :category, optional: true

  has_many :taggings, dependent: :destroy
  has_many :tags, through: :taggings
  
  has_rich_text :content

  # Scopes
  scope :published, -> { where(published: true).where("published_at <= ?", Time.current) }
  scope :drafts, -> { where(published: false) }
  scope :in_category_tree, ->(category) { where(category: category.subtree_ids) if category }
  scope :with_tag, ->(tag_name) { joins(:tags).where(tags: { name: tag_name }) }

  validates :title, presence: true
  validates :slug, presence: true, uniqueness: true

  before_validation :generate_slug, on: :create

  def publish!
    update!(published: true, published_at: Time.current)
  end

  def unpublish!
    update!(published: false, published_at: nil)
  end
  
  # Get category breadcrumbs for this post
  def category_breadcrumbs
    category&.breadcrumbs || []
  end
  
  # Check if post is in a specific category or any of its subcategories
  def in_category_tree?(target_category)
    return false unless category && target_category
    target_category.subtree_ids.include?(category.id)
  end

  private

  def generate_slug
    self.slug ||= title.to_s.parameterize
  end
end
