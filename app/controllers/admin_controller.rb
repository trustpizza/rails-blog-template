class AdminController < ApplicationController
  before_action :authenticate_user!
  before_action :require_admin
  
  # GET /admin
  def dashboard
    @stats = {
      total_users: User.count,
      active_users: User.active.count,
      inactive_users: User.inactive.count,
      total_posts: Post.count,
      published_posts: Post.published.count,
      draft_posts: Post.drafts.count,
      total_categories: Category.count,
      total_tags: Tag.count
    }
    
    @recent_users = User.order(created_at: :desc).limit(5)
    @recent_posts = Post.order(created_at: :desc).limit(5).includes(:author, :category)
  end
  
  private
  
  def require_admin
    unless current_user&.has_role?(:admin)
      redirect_to root_path, alert: 'Access denied. Admin privileges required.'
    end
  end
end