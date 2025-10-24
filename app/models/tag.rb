class Tag < ApplicationRecord
  has_many :taggings, dependent: :destroy
  
  # Specific associations for different taggable types
  has_many :post_taggings, -> { where(taggable_type: 'Post') }, class_name: 'Tagging'
  has_many :posts, through: :post_taggings, source: :taggable, source_type: 'Post'
  
  has_many :user_taggings, -> { where(taggable_type: 'User') }, class_name: 'Tagging'
  has_many :users, through: :user_taggings, source: :taggable, source_type: 'User'

  validates :name, presence: true, uniqueness: true
  
  before_validation :normalize_name
  
  scope :used, -> { joins(:taggings).distinct }
  scope :unused, -> { left_joins(:taggings).where(taggings: { id: nil }) }
  
  # Get all taggables of a specific type
  def taggables_of_type(type)
    case type.to_s.classify
    when 'Post'
      posts
    when 'User'
      users
    else
      # For future taggable types, we'd add them here
      []
    end
  end
  
  # Get all taggables (manual approach since polymorphic has_many :through is tricky)
  def all_taggables
    taggables_by_type = {}
    taggings.includes(:taggable).each do |tagging|
      type = tagging.taggable_type
      taggables_by_type[type] ||= []
      taggables_by_type[type] << tagging.taggable
    end
    taggables_by_type.values.flatten
  end
  
  # Get count of how many times this tag is used
  def usage_count
    taggings.count
  end
  
  # Get count by taggable type
  def usage_count_by_type
    taggings.group(:taggable_type).count
  end
  
  private
  
  def normalize_name
    self.name = name.strip.downcase if name.present?
  end
end
