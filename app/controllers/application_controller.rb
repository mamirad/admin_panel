class ApplicationController < ActionController::Base
  layout :get_layout
  before_action :authenticate_user!
  set_current_tenant_through_filter
  before_action :set_tenant

  def set_tenant
    set_current_tenant(current_user)
  end


  def get_layout
    current_user ? 'custom/mylayouts/admin' : 'layouts/application'
  end
end
