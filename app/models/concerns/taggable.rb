module Taggable
  extend ActiveSupport::Concern

  included do
    has_many :taggings, as: :taggable, dependent: :destroy
    has_many :tags, through: :taggings
    
    scope :with_tag, ->(tag_name) { joins(:tags).where(tags: { name: tag_name }) }
    scope :with_any_tags, ->(tag_names) { joins(:tags).where(tags: { name: tag_names }) }
    scope :with_all_tags, ->(tag_names) do
      return none if tag_names.empty?
      
      tag_names = Array(tag_names)
      joins(:taggings).joins(:tags)
        .where(tags: { name: tag_names })
        .group("#{table_name}.id")
        .having("COUNT(DISTINCT tags.id) = ?", tag_names.length)
    end
  end

  # Instance methods for working with tags
  def tag_names
    tags.pluck(:name)
  end

  def tag_names=(names)
    return if names.nil?
    
    names = Array(names)
    filtered_names = names.compact.reject(&:blank?).map(&:strip)
    self.tags = filtered_names.map { |name| Tag.find_or_create_by(name: name) }
  end

  def add_tag(name)
    tag = Tag.find_or_create_by(name: name.strip)
    tags << tag unless tags.include?(tag)
  end

  def remove_tag(name)
    tag = Tag.find_by(name: name.strip)
    tags.delete(tag) if tag
  end

  def has_tag?(name)
    tags.exists?(name: name)
  end

  def tagged_with?(tag_names)
    return false if tag_names.empty?
    
    tag_names = Array(tag_names)
    (tag_names & self.tag_names).length == tag_names.length
  end

  def tagged_with_any?(tag_names)
    return false if tag_names.empty?
    
    tag_names = Array(tag_names)
    (tag_names & self.tag_names).any?
  end
end