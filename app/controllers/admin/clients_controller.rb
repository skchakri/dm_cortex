# frozen_string_literal: true

module Admin
  class ClientsController < BaseController
    before_action :set_client, only: [:show, :edit, :update, :destroy, :settings, :update_settings]

    def index
      @clients = Client.order(created_at: :desc)
      @clients = @clients.where(status: params[:status]) if params[:status].present?
      @clients = @clients.page(params[:page]).per(20)
    end

    def show
      @users_count = @client.users.count
      @products_count = @client.client_products.count
      @orders_count = @client.orders.count
      @token_usage_this_month = @client.token_usages
                                       .where("period_start >= ?", Time.current.beginning_of_month)
                                       .sum("prompt_tokens + completion_tokens")
      @recent_requests = @client.ai_requests.order(created_at: :desc).limit(10)
    end

    def new
      @client = Client.new
    end

    def create
      @client = Client.new(client_params)

      if @client.save
        redirect_to admin_client_path(@client), notice: "Client created successfully."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @client.update(client_params)
        redirect_to admin_client_path(@client), notice: "Client updated successfully."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @client.destroy
      redirect_to admin_clients_path, notice: "Client deleted successfully."
    end

    def settings
      @available_models = available_ai_models
      @admin_user = current_user.email

      # Get change history from PaperTrail versions
      @change_history = @client.versions.order(created_at: :desc).limit(20) if @client.respond_to?(:versions)
    end

    def update_settings
      old_model = @client.default_model

      if @client.update(settings_params)
        # Log the change with admin user info
        log_settings_change(old_model, @client.default_model)

        redirect_to settings_admin_client_path(@client),
                    notice: "Settings updated successfully by #{current_user.email}"
      else
        @available_models = available_ai_models
        @admin_user = current_user.email
        flash.now[:alert] = "Failed to update settings."
        render :settings, status: :unprocessable_entity
      end
    end

    private

    def set_client
      @client = Client.find(params[:id])
    end

    def client_params
      params.require(:client).permit(
        :name,
        :business_type,
        :time_zone,
        :email,
        :slug,
        :status,
        :default_model,
        :monthly_token_quota,
        :image_quota
      )
    end

    def settings_params
      params.require(:client).permit(:default_model)
    end

    def log_settings_change(old_value, new_value)
      # Create an audit log entry
      Rails.logger.info "[ADMIN SETTINGS CHANGE] Admin: #{current_user.email} | Client: #{@client.name} (#{@client.id}) | Field: default_model | Old: #{old_value} | New: #{new_value} | Time: #{Time.current}"

      # You can also save to database if you have an audit log table
      # AuditLog.create!(
      #   user: current_user,
      #   client: @client,
      #   action: 'update_settings',
      #   field: 'default_model',
      #   old_value: old_value,
      #   new_value: new_value
      # )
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
