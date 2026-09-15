Rails.application.routes.draw do
  resources :business_partners do
    resources :partner_transactions, only: [:index, :new, :create]
  end
  resources :inventories
  resources :warehouses
  resources :items
  mount Plutus::Engine => "/plutus", :as => "plutus"
  resources :vouchers
  resources :expenses
  resources :tax_rates
  resources :accounts, only: [:index, :new, :create]
  devise_for :users
  root 'home#index'
  get 'home/doc'
end
