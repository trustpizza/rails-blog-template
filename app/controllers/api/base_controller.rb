class Api::BaseController < ActionController::API
  include ActionController::HttpAuthentication::Token::ControllerMethods
  
  before_action :authenticate_api_user!
  before_action :set_default_format
  
  rescue_from ActiveRecord::RecordNotFound, with: :record_not_found
  rescue_from ActiveRecord::RecordInvalid, with: :record_invalid
  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized
  
  protected
  
  def authenticate_api_user!
    authenticate_or_request_with_http_token do |token, options|
      @current_user = User.find_by(api_token: token)
    end
  end
  
  def current_user
    @current_user
  end
  
  def set_default_format
    request.format = :json
  end
  
  private
  
  def record_not_found(exception)
    render json: {
      error: {
        type: 'RecordNotFound',
        message: exception.message
      }
    }, status: :not_found
  end
  
  def record_invalid(exception)
    render json: {
      error: {
        type: 'RecordInvalid',
        message: exception.message,
        details: exception.record.errors.full_messages
      }
    }, status: :unprocessable_entity
  end
  
  def user_not_authorized
    render json: {
      error: {
        type: 'NotAuthorized',
        message: 'You are not authorized to perform this action'
      }
    }, status: :forbidden
  end
end