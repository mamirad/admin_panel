Rails.application.routes.draw do
  resources :partner_transactions, only: [:new, :create]
  resources :business_partners do
    resources :partner_transactions, only: [:index, :new, :create]
  end
  resources :inventories do
    collection do
      get :ledger
      get :balance
    end
  end
  scope :pos, controller: :pos do
    get '', action: :index, as: :pos
    get :search
    post :add_item
    post :increment
    post :decrement
    post :set_qty
    post :set_line_price
    post :set_line_total
    post :remove_item
    post :undo_remove
    post :set_line_discount
    post :set_order_discount
    post :apply_coupon
    delete :remove_coupon
    post :set_customer
    post :create_customer
    post :checkout
    delete :clear
    get :bootstrap
    get :ping
    get :cart_session
    post :sync
  end
  get "pos/current_sale", to: "pos#current_sale", as: :current_sale_pos
  get "pos/categories/:id/items", to: "pos#category_items", as: :pos_category_items
  namespace :admin do
    resources :coupons do
      get :generate_code, on: :collection
    end
    resources :promotions
  end
  get "sales/report.pdf", to: "sales#daily_report", as: :daily_sales_report
  resources :sales, only: [:index, :show] do
    member do
      get :receipt
      post :add_payment
      post :cancel
      patch "items/:sale_item_id", action: :update_item, as: :update_item
      delete "items/:sale_item_id", action: :cancel_item, as: :cancel_item
    end
  end
  resources :business_partners, only: [:create]
  resources :production_runs do
    post :complete, on: :member
  end
  resources :production_yield_rules
  resources :inventory_transfers
  resources :warehouses
  resources :items
  resources :categories
  mount Plutus::Engine => "/plutus", :as => "plutus"
  resources :vouchers
  resources :expenses
  resources :tax_rates
  resources :accounts, only: [:index, :new, :create] do
    get :ledger, on: :member
    collection do
      get :cash_in_shop
      patch :update_cash_in_shop
    end
  end
  devise_for :users
  get "dashboard/busiest_times", to: "home#busiest_times", as: :dashboard_busiest_times
  get "dashboard/dead_stock", to: "home#dead_stock", as: :dashboard_dead_stock
  get "dashboard/production", to: "home#production", as: :dashboard_production
  root 'home#index'
  get 'home/doc'
end
