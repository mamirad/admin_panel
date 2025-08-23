class HomeController < ApplicationController
	 add_breadcrumb "Home", :root_path
   layout 'layouts/application', only: [:doc]
   layout 'custom/mylayouts/admin', only: [:index]
   skip_before_action :authenticate_user!, only: [:doc]

  def index
  end

  def doc
  end
end
