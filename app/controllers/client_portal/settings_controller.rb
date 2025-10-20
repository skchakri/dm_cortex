# frozen_string_literal: true

module ClientPortal
  class SettingsController < BaseController
    before_action :ensure_has_client!

    def show
      @client = current_client
      @user = current_user
      @available_models = available_ai_models
    end

    def update_model
      @client = current_client

      if @client.update(client_params)
        redirect_to client_portal_settings_path, notice: "AI model updated successfully."
      else
        @user = current_user
        @available_models = available_ai_models
        flash.now[:alert] = "Failed to update AI model."
        render :show, status: :unprocessable_entity
      end
    end

    def generate_token
      @user = current_user

      # Generate a new token
      token = SecureRandom.urlsafe_base64(32)
      @user.api_token_digest = Digest::SHA256.hexdigest(token)

      if @user.save
        redirect_to client_portal_settings_path,
                    notice: "New API token generated successfully. Copy it now: #{token}"
      else
        redirect_to client_portal_settings_path, alert: "Failed to generate API token."
      end
    end

    def revoke_token
      @user = current_user
      @user.api_token_digest = nil

      if @user.save
        redirect_to client_portal_settings_path, notice: "API token revoked successfully."
      else
        redirect_to client_portal_settings_path, alert: "Failed to revoke API token."
      end
    end

    private

    def ensure_has_client!
      unless current_client
        redirect_to root_path, alert: "This page is only accessible to client users. Please log in as a client admin."
      end
    end

    def client_params
      params.require(:client).permit(:default_model)
    end

    def available_ai_models
      [
        {
          provider: "OpenAI",
          models: [
            { id: "gpt-4o", name: "GPT-4o", description: "Most capable model, best for complex tasks", type: "text" },
            { id: "gpt-4o-mini", name: "GPT-4o Mini", description: "Fast and efficient, great for most tasks", type: "text" },
            { id: "gpt-4-turbo", name: "GPT-4 Turbo", description: "Previous generation, highly capable", type: "text" },
            { id: "gpt-3.5-turbo", name: "GPT-3.5 Turbo", description: "Fast and economical", type: "text" }
          ]
        },
        {
          provider: "Ollama (Local)",
          models: [
            { id: "qwen2.5:14b", name: "Qwen 2.5 (14B)", description: "Local model, no API costs", type: "text" },
            { id: "llama3.2:latest", name: "Llama 3.2", description: "Meta's latest local model", type: "text" },
            { id: "mistral:latest", name: "Mistral", description: "Fast local inference", type: "text" }
          ]
        }
      ]
    end
  end
end
