# frozen_string_literal: true

module ClientPortal
  class UsersController < BaseController
    before_action :set_user, only: [:show, :edit, :update, :destroy, :generate_api_token, :revoke_api_token]

    def index
      @users = current_client.users.order(created_at: :desc)
      @users = @users.where(status: params[:status]) if params[:status].present?
      @users = @users.page(params[:page]).per(20)
    end

    def show
      @token_usage = @user.token_usages
                          .where("period_start >= ?", Time.current.beginning_of_month)
                          .sum("prompt_tokens + completion_tokens")
      @recent_requests = @user.ai_requests.order(created_at: :desc).limit(10)
    end

    def new
      @user = current_client.users.new
    end

    def create
      @user = current_client.users.new(user_params)
      @user.password = SecureRandom.hex(16) if @user.password.blank?

      if @user.save
        redirect_to client_portal_user_path(@user), notice: "User created successfully."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @user.update(user_params)
        redirect_to client_portal_user_path(@user), notice: "User updated successfully."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @user.destroy
      redirect_to client_portal_users_path, notice: "User deleted successfully."
    end

    def generate_api_token
      token = @user.generate_api_token
      @user.save!

      flash[:notice] = "API token generated successfully. Please save it securely."
      flash[:api_token] = token # Show once
      redirect_to client_portal_user_path(@user)
    end

    def revoke_api_token
      @user.update!(api_token_digest: nil)
      redirect_to client_portal_user_path(@user), notice: "API token revoked successfully."
    end

    def import
    end

    def import_csv
      unless params[:file].present?
        redirect_to import_client_portal_users_path, alert: "Please select a CSV file to upload"
        return
      end

      require 'csv'

      success_count = 0
      error_count = 0
      errors = []

      CSV.foreach(params[:file].path, headers: true, header_converters: :symbol) do |row|
        begin
          user = current_client.users.create!(
            email: row[:email],
            password: row[:password] || SecureRandom.hex(16),
            role: row[:role] || 'user',
            status: row[:status] || 'active',
            monthly_limit: row[:monthly_limit]&.to_i,
            user_type: row[:user_type],
            active: row[:active]&.downcase == 'true' || row[:active] == '1' || true
          )
          success_count += 1
        rescue => e
          error_count += 1
          errors << "Row #{row.to_h}: #{e.message}"
        end
      end

      if error_count > 0
        flash[:alert] = "Imported #{success_count} users with #{error_count} errors. Errors: #{errors.first(5).join('; ')}"
      else
        flash[:notice] = "Successfully imported #{success_count} users"
      end

      redirect_to client_portal_users_path
    end

    private

    def set_user
      @user = current_client.users.find(params[:id])
    end

    def user_params
      params.require(:user).permit(
        :email,
        :password,
        :password_confirmation,
        :role,
        :status,
        :monthly_limit,
        :user_type,
        :active
      )
    end
  end
end
