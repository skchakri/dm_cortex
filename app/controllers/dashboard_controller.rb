# frozen_string_literal: true

class DashboardController < ApplicationController
  before_action :authenticate_user!

  def index
    # Redirect based on user role
    if current_user.admin_role?
      redirect_to admin_dashboard_path
    elsif current_user.client_admin_role?
      redirect_to client_portal_dashboard_path
    else
      render :user_welcome
    end
  end
end
