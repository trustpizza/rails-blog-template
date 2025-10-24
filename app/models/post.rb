class Post < ApplicationRecord
  belongs_to :author, class_name: "User", optional: false
  belongs_to :category, optional: true

  has_many :taggings, dependent: :destroy
  has_many :tags, through: :taggings
  
  has_rich_text :content

  # Scopes
  scope :published, -> { where(published: true).where("published_at <= ?", Time.current) }
  scope :drafts, -> { where(published: false) }

    validates :title, presence: true
  validates :slug, presence: true, uniqueness: true

  before_validation :generate_slug, on: :create

  def publish!
    update!(published: true, published_at: Time.current)
  end

  def unpublish!
    update!(published: false, published_at: nil)
  end

  private

  def generate_slug
    self.slug ||= title.to_s.parameterize
  end
end
