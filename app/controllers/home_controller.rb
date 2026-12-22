class HomeController < ApplicationController
	 add_breadcrumb "Home", :root_path
   layout 'layouts/application', only: [:doc]
   layout 'custom/mylayouts/admin', only: [:index]
   skip_before_action :authenticate_user!, only: [:doc]

  def index
    @period = Dashboard::Period.new(params)
    @kpis = Dashboard::Kpis.new(@period).call
    @trends = Dashboard::SalesTrend.new(@period).call
    @top_products = Dashboard::TopProducts.new(@period).call
    @breakdowns = Dashboard::Breakdowns.new(@period).call
    @stock_alerts = Dashboard::StockAlerts.new(@period).call
    @operations = Dashboard::Operations.new(@period).call
    @receivables = Dashboard::Receivables.new(@period).call
    @production_runs_exist = Dashboard::Production.new(@period).has_runs?
    @discounts = Dashboard::Discounts.new(@period).call
  end

  def busiest_times
    @period = Dashboard::Period.new(params)
    @busiest_times = Dashboard::Breakdowns.new(@period).busiest_times
    render partial: "home/busiest_times"
  end

  def dead_stock
    @period = Dashboard::Period.new(params)
    @dead_stock = Dashboard::StockAlerts.new(@period).dead_stock
    render partial: "home/dead_stock"
  end

  def production
    @period = Dashboard::Period.new(params)
    @production = Dashboard::Production.new(@period).call
    render partial: "home/production"
  end

  def doc
    render json: {
      "dashboard": {
        "test": "test"
      }
    }   
  end
end
