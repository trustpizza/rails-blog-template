class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  enum role: { viewer: 0, author: 1, publisher: 2, admin: 3 }

  has_many :posts, foreign_key: :author_id, dependent: :nullify
end
