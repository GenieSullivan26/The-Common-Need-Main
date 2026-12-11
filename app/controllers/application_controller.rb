# frozen_string_literal: true

class ApplicationController < ActionController::Base
  include Authentication
  include Pundit::Authorization

  before_action :require_authentication
  after_action :verify_authorized, unless: :skip_pundit_verification?
  helper_method :current_local_node_code

  rescue_from Pundit::NotAuthorizedError, with: :handle_unauthorized

  private

  def pundit_user
    Current.user
  end

  def current_local_node_code
    Current.user&.node_code.presence || CommonNeed.local_node_code
  end

  def skip_pundit_verification?
    is_a?(Rails::HealthController) || is_a?(PwaController)
  end

  def handle_unauthorized
    respond_to do |format|
      format.json { render json: { error: "Forbidden: insufficient role permissions" }, status: :forbidden }
      format.any { redirect_to "/login", alert: "Sign in with an authorized account to access this portal." }
    end
  end
end
