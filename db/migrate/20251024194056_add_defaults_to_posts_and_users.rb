class AddDefaultsToPostsAndUsers < ActiveRecord::Migration[7.1]
  def change
    # Add default values for Post model
    change_column_default :posts, :published, false
    change_column_default :posts, :featured, false
    
    # Add default value for User model
    change_column_default :users, :role, 0  # viewer = 0
  end
end
