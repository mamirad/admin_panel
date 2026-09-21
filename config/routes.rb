Rails.application.routes.draw do
  resources :business_partners do
    resources :partner_transactions, only: [:index, :new, :create]
  end
  resources :inventories do
    collection do
      get :ledger
      get :balance
    end
  end
  resources :production_runs
  resources :production_yield_rules
  resources :inventory_transfers
  resources :warehouses
  resources :items
  mount Plutus::Engine => "/plutus", :as => "plutus"
  resources :vouchers
  resources :expenses
  resources :tax_rates
  resources :accounts, only: [:index, :new, :create] do
    get :ledger, on: :member
  end
  devise_for :users
  root 'home#index'
  get 'home/doc'
end
