Rails.application.routes.draw do
  mount Plutus::Engine => "/plutus", :as => "plutus"
  resources :customers
  resources :vouchers
  resources :expenses
  resources :tax_rates
  resources :products
  resources :accounts, only: [:index, :new, :create]
  devise_for :users
  root 'home#index'
  get 'home/doc'
end
