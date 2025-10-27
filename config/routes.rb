Rails.application.routes.draw do
  resources :organizations
  devise_for :users
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check
  
  # API Routes
  namespace :api do
    namespace :v1 do
      # Admin routes
      get 'admin/dashboard', to: 'admin#dashboard'
      
      resources :users do
        member do
          patch :activate
          patch :deactivate
        end
      end
      
      resources :posts do
        member do
          patch :publish
          patch :unpublish
        end
        collection do
          get :drafts
          get :search
        end
      end
      
      resources :categories do
        member do
          get :posts
        end
        collection do
          get :tree
        end
      end
      
      resources :tags do
        member do
          get :posts
        end
        collection do
          get :popular
          get :search
          post :bulk_create
        end
      end
    end
  end
  
  # Frontend Routes (for testing)
  # Admin routes
  get 'admin', to: 'admin#dashboard'
  get 'admin/dashboard', to: 'admin#dashboard'
  
  resources :users do
    member do
      patch :activate
      patch :deactivate
    end
  end
  
  resources :categories, only: [:index, :show, :new, :create, :edit, :update, :destroy]
  
  resources :tags do
    collection do
      get :popular
    end
  end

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
