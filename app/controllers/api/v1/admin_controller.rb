class Api::V1::AdminController < Api::V1::BaseController
  before_action :require_admin
  
  # GET /api/v1/admin/dashboard
  def dashboard
    stats = {
      total_users: User.count,
      active_users: User.active.count,
      inactive_users: User.inactive.count,
      total_posts: Post.count,
      published_posts: Post.published.count,
      draft_posts: Post.drafts.count,
      total_categories: Category.count,
      total_tags: Tag.count
    }
    
    recent_users = User.order(created_at: :desc).limit(5)
    recent_posts = Post.order(created_at: :desc).limit(5).includes(:author, :category)
    
    render json: {
      stats: stats,
      recent_users: recent_users.map { |user| user_json(user) },
      recent_posts: recent_posts.map { |post| post_summary_json(post) }
    }
  end
  
  private
  
  def require_admin
    unless current_user&.has_role?(:admin)
      render json: {
        error: {
          type: 'Forbidden',
          message: 'Admin privileges required'
        }
      }, status: :forbidden
    end
  end
  
  def user_json(user)
    {
      id: user.id,
      email: user.email,
      role: user.role,
      active: user.active,
      created_at: user.created_at,
      posts_count: user.posts.count
    }
  end
  
  def post_summary_json(post)
    {
      id: post.id,
      title: post.title,
      published: post.published,
      author: post.author.email,
      category: post.category&.name,
      created_at: post.created_at
    }
  end
end