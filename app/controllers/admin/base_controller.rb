module Admin
  class BaseController < ApplicationController
    before_action :require_admin_access

    private

    def require_admin_access
      return if current_user&.admin? || current_user&.accountant?

      redirect_to root_path, alert: "You are not allowed to access administration."
    end
  end
end