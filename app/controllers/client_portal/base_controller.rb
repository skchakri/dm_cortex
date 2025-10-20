# frozen_string_literal: true

module ClientPortal
  class BaseController < ApplicationController
    before_action :authenticate_user!
    before_action :ensure_client_admin!

    layout "client_portal"

    private

    def ensure_client_admin!
      unless current_user.client_admin_role? || current_user.admin_role?
        redirect_to root_path, alert: "Access denied. Client admin privileges required."
      end
    end

    def current_client
      @current_client ||= current_user.client
    end
    helper_method :current_client
  end
end
