class CreatePosts < ActiveRecord::Migration[7.1]
  def change
    create_table :posts do |t|
      t.string :title
      t.string :slug
      t.references :author, null: false, foreign_key: { to_table: :users }
      t.boolean :published
      t.datetime :published_at
      t.boolean :featured
      t.references :category, null: false, foreign_key: true

      t.timestamps
    end
    add_index :posts, :slug
  end
end
