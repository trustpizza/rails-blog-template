Rails.application.routes.draw do
  devise_for :users
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check
  
  resources :categories, only: [:index, :show, :new, :create, :edit, :update, :destroy]

  resources :posts do
    member do
      patch :publish   # /posts/:id/publish
      patch :unpublish # /posts/:id/unpublish
      patch :toggle_live # optional combined toggle
    end
    collection do
      get :drafts
    end
  end

  root "posts#index"
end
