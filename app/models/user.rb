class User < ApplicationRecord
  include Taggable
  
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  enum role: { viewer: 0, author: 1, publisher: 2, admin: 3 }, _default: 'viewer'

  has_many :posts, foreign_key: :author_id, dependent: :destroy
  
  # Scopes for user management
  scope :active, -> { where(active: true) }
  scope :inactive, -> { where(active: false) }
  
  # API token generation
  before_create :generate_api_token
  
  # Convenience method for expertise tags
  def expertise_areas
    tag_names
  end
  
  def expertise_areas=(areas)
    self.tag_names = areas
  end
  
  def regenerate_api_token!
    self.api_token = generate_unique_token
    save!
  end
  
  # Account management methods
  def activate!
    update!(active: true)
  end
  
  def deactivate!
    update!(active: false)
  end
  
  def active_for_authentication?
    super && active?
  end
  
  def inactive_message
    active? ? super : :account_inactive
  end
  
  private
  
  def generate_api_token
    self.api_token = generate_unique_token
  end
  
  def generate_unique_token
    loop do
      token = SecureRandom.urlsafe_base64(32)
      break token unless User.exists?(api_token: token)
    end
  end
end
