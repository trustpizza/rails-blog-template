class MakeTaggingsPolymorphic < ActiveRecord::Migration[7.1]
  def up
    # Add polymorphic columns
    add_column :taggings, :taggable_type, :string
    add_column :taggings, :taggable_id, :bigint
    
    # Migrate existing data
    execute <<~SQL
      UPDATE taggings 
      SET taggable_type = 'Post', taggable_id = post_id
      WHERE post_id IS NOT NULL
    SQL
    
    # Add index for polymorphic association
    add_index :taggings, [:taggable_type, :taggable_id]
    
    # Remove old post_id column and foreign key
    remove_foreign_key :taggings, :posts
    remove_column :taggings, :post_id
  end
  
  def down
    # Add back post_id column
    add_column :taggings, :post_id, :bigint
    
    # Migrate data back
    execute <<~SQL
      UPDATE taggings 
      SET post_id = taggable_id
      WHERE taggable_type = 'Post'
    SQL
    
    # Remove polymorphic columns
    remove_index :taggings, [:taggable_type, :taggable_id]
    remove_column :taggings, :taggable_type
    remove_column :taggings, :taggable_id
    
    # Add back foreign key
    add_foreign_key :taggings, :posts
  end
end
