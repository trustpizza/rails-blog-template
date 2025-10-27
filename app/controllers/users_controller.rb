class UsersController < ApplicationController
  before_action :authenticate_user!
  before_action :require_admin
  before_action :set_user, only: [:show, :edit, :update, :destroy, :activate, :deactivate]
  
  # GET /users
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
    
    @users = @users.order(:email)
  end
  
  # GET /users/1
  def show
    @user_posts = @user.posts.includes(:category, :tags).order(created_at: :desc).limit(10)
  end
  
  # GET /users/1/edit
  def edit
  end
  
  # PATCH/PUT /users/1
  def update
    # Prevent users from changing their own role or status
    if @user == current_user
      params[:user].delete(:role)
      params[:user].delete(:active)
    end
    
    # Handle role updates with Rolify
    if params[:user][:role].present? && @user != current_user
      @user.assign_role(params[:user][:role])
    end
    
    if @user.update(user_params.except(:role))
      redirect_to @user, notice: 'User was successfully updated.'
      redirect_to @user, notice: 'User was successfully updated.'
    else
      render :edit
    end
  end
  
  # DELETE /users/1
  def destroy
    if @user == current_user
      redirect_to users_path, alert: 'You cannot delete your own account.'
      return
    end
    
    @user.destroy
    redirect_to users_path, notice: 'User was successfully deleted.'
  end
  
  # PATCH /users/1/activate
  def activate
    if @user == current_user
      respond_to do |format|
        format.html { redirect_to users_path, alert: 'You cannot change your own account status.' }
        format.json { render json: { error: 'You cannot change your own account status.' }, status: :forbidden }
        format.turbo_stream { render turbo_stream: turbo_stream.replace("user_#{@user.id}_status", partial: 'users/status_error', locals: { user: @user, error: 'You cannot change your own account status.' }) }
      end
      return
    end
    
    @user.activate!
    respond_to do |format|
      format.html { redirect_to @user, notice: 'User account has been activated.' }
      format.json { render json: { status: 'activated', message: 'User account has been activated.', user: { id: @user.id, email: @user.email, active: @user.active } } }
      format.turbo_stream { 
        render turbo_stream: [
          turbo_stream.update("user_#{@user.id}_status", partial: 'users/status', locals: { user: @user }),
          turbo_stream.update("user_#{@user.id}_actions", partial: 'users/action_buttons', locals: { user: @user })
        ]
      }
    end
  end
  
  # PATCH /users/1/deactivate
  def deactivate
    if @user == current_user
      respond_to do |format|
        format.html { redirect_to users_path, alert: 'You cannot change your own account status.' }
        format.json { render json: { error: 'You cannot change your own account status.' }, status: :forbidden }
        format.turbo_stream { render turbo_stream: turbo_stream.replace("user_#{@user.id}_status", partial: 'users/status_error', locals: { user: @user, error: 'You cannot change your own account status.' }) }
      end
      return
    end
    
    @user.deactivate!
    respond_to do |format|
      format.html { redirect_to @user, notice: 'User account has been deactivated.' }
      format.json { render json: { status: 'deactivated', message: 'User account has been deactivated.', user: { id: @user.id, email: @user.email, active: @user.active } } }
      format.turbo_stream { 
        render turbo_stream: [
          turbo_stream.update("user_#{@user.id}_status", partial: 'users/status', locals: { user: @user }),
          turbo_stream.update("user_#{@user.id}_actions", partial: 'users/action_buttons', locals: { user: @user })
        ]
      }
    end
  end
  
  private
  
  def set_user
    @user = User.find(params[:id])
  end
  
  def user_params
    params.require(:user).permit(:email, :role, :active)
  end
  
  def require_admin
    unless current_user&.has_role?(:admin)
      redirect_to root_path, alert: 'Access denied. Admin privileges required.'
    end
  end
  
  def available_roles
    Role.all.pluck(:name).map { |role| [role.humanize, role] }
  end
  
  helper_method :available_roles
end