class User < ApplicationRecord
  rolify
  include Taggable
  
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :invitable, :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  before_validation :assign_role_to_account_owner

  belongs_to :organization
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
  
  # Dynamic role methods following the Medium post pattern
  def role
    roles.first&.name || 'viewer'
  end
  
  def role=(role_name)
    assign_role(role_name)
  end
  
  # Dynamic role checking method - use this instead of individual role methods
  def has_role_of?(role_name)
    has_role?(role_name.to_sym)
  end
  
  # Check if user has any of the specified roles
  def has_any_role_of?(*role_names)
    role_names.any? { |role| has_role?(role.to_sym) }
  end
  
  # Check if user can perform blog actions (for backwards compatibility)
  def can_create_posts?
    superadmin? || has_any_role_of?('author', 'publisher', 'admin')
  end
  
  def can_publish_posts?
    superadmin? || has_any_role_of?('publisher', 'admin')
  end
  
  def can_manage_users?
    superadmin? || has_role?(:admin)
  end
  
  # Superadmin methods - superadmins have all permissions regardless of organization
  def superadmin?
    has_role?(:superadmin)
  end
  
  def can_manage_organization?(org = nil)
    return true if superadmin?
    return false unless org || organization
    
    target_org = org || organization
    has_role?(:admin) && organization == target_org
  end
  
  def can_manage_any_organization?
    superadmin?
  end
  
  # Mapping-specific permissions (examples for future use)
  def can_create_maps?
    superadmin? || has_any_role_of?('mapper', 'map_reviewer', 'map_admin', 'admin')
  end
  
  def can_approve_maps?
    superadmin? || has_any_role_of?('map_reviewer', 'map_admin', 'admin')
  end
  
  # Get all available roles for this user type
  def available_roles
    Role.all.pluck(:name).uniq
  end
  
  # Assign a single role (removing others)
  def assign_role(role_name)
    return if role_name.blank?
    
    # Remove all existing roles
    roles.clear
    
    # Add the new role
    add_role(role_name.to_sym)
  end
  
  # Add role without removing others (for multiple roles)
  def add_user_role(role_name)
    add_role(role_name.to_sym) unless has_role?(role_name.to_sym)
  end
  
  # Remove specific role
  def remove_user_role(role_name)
    remove_role(role_name.to_sym) if has_role?(role_name.to_sym)
  end
  
  # Get user's roles as array of strings
  def user_roles
    roles.pluck(:name)
  end
  
  private

  def assign_role_to_account_owner
    # Default to viewer role unless invited with a specific role
    if self.new_record? && !has_any_role?
      add_role(:viewer)
    end
  end
  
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
