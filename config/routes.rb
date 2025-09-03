Rails.application.routes.draw do
  resources :contacts
  resources :campaigns do
    member do
      get :run
    end
  end
  resources :wa_messages do
    member do
      get :resend
    end
  end
  resources :devices do
    member do
      get :scan_qr
    end
  end
  devise_for :users
  root 'home#index'
  get 'home/doc'
  namespace :api do
    resources :wa_messages
  end
end
