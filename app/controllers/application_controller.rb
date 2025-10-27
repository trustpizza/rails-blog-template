class ApplicationController < ActionController::Base
  before_action :authenticate_user!, except: [:index, :show]
  before_action :configure_permitted_parameters, if: :devise_controller?

  protected

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [:role])
    devise_parameter_sanitizer.permit(:account_update, keys: [:role])
  end

  # Authorization helper methods
  def require_author_or_above
    unless current_user&.can_create_posts?
      redirect_to root_path, alert: 'You must be an author or above to perform this action.'
    end
  end

  def require_publisher_or_above
    unless current_user&.can_publish_posts?
      redirect_to root_path, alert: 'You must be a publisher or admin to perform this action.'
    end
  end

  def require_admin
    unless current_user&.has_role?(:admin)
      redirect_to root_path, alert: 'You must be an admin to perform this action.'
    end
  end

  # Check if current user can edit a specific post
  def can_edit_post?(post)
    return false unless current_user
    
    # Admins can edit any post
    return true if current_user.has_role?(:admin)
    
    # Publishers can edit any post
    return true if current_user.has_role?(:publisher)
    
    # Authors can only edit their own posts
    current_user.can_create_posts? && post.author == current_user
  end

  # Check if current user can publish/unpublish posts
  def can_publish_posts?
    current_user&.can_publish_posts?
  end
  
  # Make these methods available to views
  helper_method :can_edit_post?, :can_publish_posts?
end
