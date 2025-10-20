Rails.application.routes.draw do
  devise_for :users
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Root and Dashboard
  root "dashboard#index"
  get "dashboard", to: "dashboard#index", as: :dashboard

  # Admin Portal
  namespace :admin do
    get "dashboard", to: "dashboard#index", as: :dashboard
    resources :clients do
      member do
        get :settings
        patch :update_settings
      end
    end
    get "ai_models", to: "ai_models#index", as: :ai_models
  end

  # Client Portal
  namespace :client_portal do
    get "dashboard", to: "dashboard#index", as: :dashboard

    # Unified Settings (AI Model + API Token)
    resource :settings, only: [:show] do
      patch :update_model, on: :member
      post :generate_token, on: :member
      delete :revoke_token, on: :member
    end

    # API Documentation
    get "api_docs", to: "api_docs#index", as: :api_docs

    # Legacy routes (kept for backward compatibility)
    resource :ai_settings, only: [:show, :update]
    resource :api_token, only: [:show, :create, :destroy]
    get "usage_analytics", to: "usage_analytics#index", as: :usage_analytics

    resources :users do
      member do
        post :generate_api_token
        delete :revoke_api_token
      end
      collection do
        get :import
        post :import_csv
      end
    end

    resources :products do
      member do
        post :generate_embedding
      end
      collection do
        post :bulk_generate_embeddings
        get :import
        post :import_csv
      end
    end

    resources :orders, only: [:index, :show] do
      collection do
        get :import
        post :import_csv
      end
    end
  end

  # API Routes
  namespace :api do
    namespace :v1 do
      # Content generation and translation
      post "content/generate", to: "content#generate"
      post "content/translate", to: "content#translate"
      post "content/embed", to: "content#embed"

      # Image generation
      post "images/generate", to: "images#generate"

      # Recommendations
      post "recommendations/reorder", to: "recommendations#reorder"
      post "recommendations/complementary", to: "recommendations#complementary"
      post "recommendations/query", to: "recommendations#query"

      # Orders
      resources :orders, only: [:index, :show] do
        collection do
          post :ingest
        end
      end
    end
  end
end
