class Api::V1::UsersController < Api::V1::BaseController
  before_action :require_admin
  before_action :set_user, only: [:show, :update, :destroy, :activate, :deactivate]
  
  # GET /api/v1/users
  def index
    @users = User.includes(:posts)
    
    # Filter by status if specified
    case params[:status]
    when 'active'
      @users = @users.active
    when 'inactive'
      @users = @users.inactive
    end
    
    # Filter by role if specified
    if params[:role].present? && User.roles.key?(params[:role])
      @users = @users.where(role: params[:role])
    end
    
    # Search functionality
    if params[:search].present?
      search_term = "%#{params[:search]}%"
      @users = @users.where("email ILIKE ?", search_term)
    end
    
    @users = @users.order(:email).limit(50)
    
    render json: {
      users: @users.map { |user| user_json(user) },
      meta: {
        count: @users.count,
        filters: {
          status: params[:status],
          role: params[:role],
          search: params[:search]
        }
      }
    }
  end
  
  # GET /api/v1/users/1
  def show
    user_posts = @user.posts.includes(:category, :tags).order(created_at: :desc).limit(10)
    
    render json: {
      user: user_detail_json(@user),
      recent_posts: user_posts.map { |post| post_summary_json(post) }
    }
  end
  
  # PATCH/PUT /api/v1/users/1
  def update
    # Prevent users from changing their own role or status
    if @user == current_user
      update_params = user_params.except(:role, :active)
    else
      update_params = user_params
    end
    
    if @user.update(update_params)
      render json: {
        user: user_detail_json(@user),
        message: 'User was successfully updated.'
      }
    else
      render json: {
        error: {
          type: 'ValidationError',
          message: 'Failed to update user',
          details: @user.errors.full_messages
        }
      }, status: :unprocessable_entity
    end
  end
  
  # DELETE /api/v1/users/1
  def destroy
    if @user == current_user
      render json: {
        error: {
          type: 'Forbidden',
          message: 'You cannot delete your own account'
        }
      }, status: :forbidden
      return
    end
    
    @user.destroy
    render json: {
      message: 'User was successfully deleted.'
    }
  end
  
  # PATCH /api/v1/users/1/activate
  def activate
    if @user == current_user
      render json: {
        error: {
          type: 'Forbidden',
          message: 'You cannot change your own account status'
        }
      }, status: :forbidden
      return
    end
    
    @user.activate!
    render json: {
      user: user_detail_json(@user),
      message: 'User account has been activated.'
    }
  end
  
  # PATCH /api/v1/users/1/deactivate
  def deactivate
    if @user == current_user
      render json: {
        error: {
          type: 'Forbidden',
          message: 'You cannot change your own account status'
        }
      }, status: :forbidden
      return
    end
    
    @user.deactivate!
    render json: {
      user: user_detail_json(@user),
      message: 'User account has been deactivated.'
    }
  end
  
  private
  
  def set_user
    @user = User.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: {
      error: {
        type: 'NotFound',
        message: 'User not found'
      }
    }, status: :not_found
  end
  
  def user_params
    params.require(:user).permit(:email, :role, :active)
  end
  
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
  
  def user_detail_json(user)
    {
      id: user.id,
      email: user.email,
      role: user.role,
      active: user.active,
      created_at: user.created_at,
      updated_at: user.updated_at,
      posts_count: user.posts.count,
      published_posts_count: user.posts.published.count,
      draft_posts_count: user.posts.drafts.count
    }
  end
  
  def post_summary_json(post)
    {
      id: post.id,
      title: post.title,
      published: post.published,
      category: post.category&.name,
      tags: post.tags.pluck(:name),
      created_at: post.created_at
    }
  end
end