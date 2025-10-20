# frozen_string_literal: true

module ClientPortal
  class AiSettingsController < BaseController
    def show
      @client = current_client
      @available_models = available_ai_models
    end

    def update
      @client = current_client

      if @client.update(client_params)
        redirect_to client_portal_ai_settings_path, notice: "AI settings updated successfully."
      else
        @available_models = available_ai_models
        render :show, status: :unprocessable_entity
      end
    end

    private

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
