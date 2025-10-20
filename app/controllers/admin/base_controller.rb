# frozen_string_literal: true

module Admin
  class BaseController < ApplicationController
    before_action :authenticate_user!
    before_action :ensure_admin!

    layout "admin"

    private

    def ensure_admin!
      unless current_user.admin_role?
        redirect_to root_path, alert: "Access denied. Admin privileges required."
      end
    end
  end
end
