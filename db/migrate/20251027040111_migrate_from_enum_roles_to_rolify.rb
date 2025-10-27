class MigrateFromEnumRolesToRolify < ActiveRecord::Migration[7.1]
  def up
    # First, migrate existing roles to Rolify
    User.find_each do |user|
      case user.role
      when 'admin'
        user.add_role(:admin)
      when 'publisher'
        user.add_role(:publisher)
      when 'author'
        user.add_role(:author)
      when 'viewer'
        # Viewers get no roles (default state)
      end
    end
    
    # Then remove the old role column
    remove_column :users, :role
  end
  
  def down
    # Restore the role column
    add_column :users, :role, :integer, default: 0
    
    # Migrate roles back from Rolify to enum
    User.find_each do |user|
      if user.has_role?(:admin)
        user.update_column(:role, 3)
      elsif user.has_role?(:publisher)
        user.update_column(:role, 2)
      elsif user.has_role?(:author)
        user.update_column(:role, 1)
      else
        user.update_column(:role, 0) # viewer
      end
    end
  end
end
