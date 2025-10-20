# frozen_string_literal: true

module ClientPortal
  class ApiTokenController < BaseController
    def show
      @user = current_user
      # Only show the digest, not the actual token (for security)
    end

    def create
      @user = current_user

      # Generate a new token
      token = SecureRandom.urlsafe_base64(32)
      @user.api_token_digest = Digest::SHA256.hexdigest(token)

      if @user.save
        # Store the actual token in flash to show once
        flash.now[:token] = token
        flash.now[:notice] = "New API token generated successfully. Copy it now - you won't be able to see it again!"
        @show_token = token
        render :show
      else
        flash.now[:alert] = "Failed to generate API token."
        render :show, status: :unprocessable_entity
      end
    end

    def destroy
      @user = current_user
      @user.api_token_digest = nil

      if @user.save
        redirect_to client_portal_api_token_path, notice: "API token revoked successfully."
      else
        flash.now[:alert] = "Failed to revoke API token."
        render :show, status: :unprocessable_entity
      end
    end
  end
end
