# ABOUTME: Provides shared controller behavior and authentication helpers.
# ABOUTME: Centralizes API token validation for protected endpoints.
class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern, if: -> { request.format.html? }

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  private

  attr_reader :current_user

  def authenticate_user!
    header = request.authorization.to_s
    unless header.start_with?("Bearer ")
      render json: { error: "missing_token" }, status: :unauthorized
      return
    end

    token = header.delete_prefix("Bearer ").strip
    digest = UserToken.digest_token(token)
    user_token = UserToken.find_by(token_digest: digest)
    unless user_token
      render json: { error: "invalid_token" }, status: :unauthorized
      return
    end

    @current_user = user_token.user
  end
end
