class Organization < ApplicationRecord
  has_many :users, dependent: :restrict_with_error
  has_one_attached :logo
  
  validates :name, presence: true, uniqueness: true
  validates :description, presence: true
  
  # Get admin users for this organization
  def admins
    users.joins(:roles).where(roles: { name: 'admin' })
  end
  
  # Check if a user is an admin of this organization
  def user_is_admin?(user)
    return false unless user
    user.has_role?(:admin) && users.include?(user)
  end
end
