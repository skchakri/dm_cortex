# frozen_string_literal: true

module Api
  module V1
    class BaseController < ActionController::API
      include ActionController::HttpAuthentication::Token::ControllerMethods

      before_action :authenticate_api_request!
      before_action :check_rate_limit

      rescue_from ActiveRecord::RecordNotFound, with: :render_not_found
      rescue_from ActiveRecord::RecordInvalid, with: :render_unprocessable_entity
      rescue_from Ai::BaseService::QuotaExceededError, with: :render_quota_exceeded
      rescue_from ActionController::ParameterMissing, with: :render_bad_request

      private

      def authenticate_api_request!
        authenticate_token || render_unauthorized
      end

      def authenticate_token
        authenticate_with_http_token do |token, _options|
          token_digest = Digest::SHA256.hexdigest(token)
          @current_user = User.find_by(api_token_digest: token_digest)

          if @current_user
            # Multi-tenancy is already set by TenantMiddleware
            # But we ensure user has access
            if @current_user.status_active?
              Current.user = @current_user
              Current.client = @current_user.client
              true
            else
              false
            end
          else
            false
          end
        end
      end

      def current_user
        @current_user
      end

      def current_client
        Current.client
      end

      def check_rate_limit
        # Rack::Attack will handle rate limiting at middleware level
        # This is a placeholder for additional API-specific limits
        true
      end

      # Response helpers
      def render_success(data = {}, status: :ok, meta: {})
        render json: {
          success: true,
          data: data,
          meta: meta.merge(timestamp: Time.current.iso8601)
        }, status: status
      end

      def render_error(message, status: :unprocessable_entity, errors: [])
        render json: {
          success: false,
          error: {
            message: message,
            details: errors
          },
          meta: { timestamp: Time.current.iso8601 }
        }, status: status
      end

      # Error handlers
      def render_unauthorized
        render json: {
          success: false,
          error: {
            message: "Unauthorized - Invalid or missing API token"
          },
          meta: { timestamp: Time.current.iso8601 }
        }, status: :unauthorized
      end

      def render_not_found(exception)
        render_error(
          "Resource not found: #{exception.message}",
          status: :not_found
        )
      end

      def render_unprocessable_entity(exception)
        render_error(
          "Validation failed",
          status: :unprocessable_entity,
          errors: exception.record.errors.full_messages
        )
      end

      def render_quota_exceeded(exception)
        render_error(
          exception.message,
          status: :payment_required,
          errors: ["Please upgrade your plan or wait until quota resets"]
        )
      end

      def render_bad_request(exception)
        render_error(
          "Bad request: #{exception.message}",
          status: :bad_request
        )
      end
    end
  end
end
