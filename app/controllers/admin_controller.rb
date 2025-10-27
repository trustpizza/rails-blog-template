class AdminController < ApplicationController
  before_action :authenticate_user!
  before_action :require_admin
  
  # GET /admin
  def dashboard
    # Handle organization filtering for superadmins
    @selected_organization = nil
    if current_user.superadmin? && params[:organization_id].present?
      @selected_organization = Organization.find(params[:organization_id])
    end
    
    # Build stats based on current user permissions and selected organization
    if current_user.superadmin?
      build_superadmin_stats
    else
      build_admin_stats
    end
    
    # Get recent users and posts based on permissions
    if current_user.superadmin?
      if @selected_organization
        @recent_users = @selected_organization.users.order(created_at: :desc).limit(5)
        @recent_posts = Post.joins(:author).where(users: { organization: @selected_organization })
                           .order(created_at: :desc).limit(5).includes(:author, :category)
      else
        @recent_users = User.order(created_at: :desc).limit(5)
        @recent_posts = Post.order(created_at: :desc).limit(5).includes(:author, :category)
      end
    else
      # Regular admin - only show users and posts from their organization
      @recent_users = current_user.organization.users.order(created_at: :desc).limit(5)
      @recent_posts = Post.joins(:author).where(users: { organization: current_user.organization })
                         .order(created_at: :desc).limit(5).includes(:author, :category)
    end
  end
  
  private
  
  def require_admin
    unless current_user&.can_manage_users?
      redirect_to root_path, alert: 'Access denied. Admin privileges required.'
    end
  end
  
  def build_superadmin_stats
    if @selected_organization
      # Stats for selected organization
      @stats = {
        total_users: @selected_organization.users.count,
        active_users: @selected_organization.users.active.count,
        inactive_users: @selected_organization.users.inactive.count,
        total_posts: Post.joins(:author).where(users: { organization: @selected_organization }).count,
        published_posts: Post.joins(:author).where(users: { organization: @selected_organization }).published.count,
        draft_posts: Post.joins(:author).where(users: { organization: @selected_organization }).drafts.count,
        total_categories: Category.count,
        total_tags: Tag.count,
        total_organizations: Organization.count,
        current_organization: @selected_organization.name
      }
    else
      # System-wide stats
      @stats = {
        total_users: User.count,
        active_users: User.active.count,
        inactive_users: User.inactive.count,
        total_posts: Post.count,
        published_posts: Post.published.count,
        draft_posts: Post.drafts.count,
        total_categories: Category.count,
        total_tags: Tag.count,
        total_organizations: Organization.count
      }
    end
  end
  
  def build_admin_stats
    # Regular admin - only their organization's stats
    org = current_user.organization
    @stats = {
      total_users: org.users.count,
      active_users: org.users.active.count,
      inactive_users: org.users.inactive.count,
      total_posts: Post.joins(:author).where(users: { organization: org }).count,
      published_posts: Post.joins(:author).where(users: { organization: org }).published.count,
      draft_posts: Post.joins(:author).where(users: { organization: org }).drafts.count,
      total_categories: Category.count,
      total_tags: Tag.count,
      current_organization: org.name
    }
  end
end