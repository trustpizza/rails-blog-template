class User < ApplicationRecord
  include Taggable
  
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  enum role: { viewer: 0, author: 1, publisher: 2, admin: 3 }, _default: 'viewer'

  has_many :posts, foreign_key: :author_id, dependent: :destroy
  
  # Convenience method for expertise tags
  def expertise_areas
    tag_names
  end
  
  def expertise_areas=(areas)
    self.tag_names = areas
  end
end
