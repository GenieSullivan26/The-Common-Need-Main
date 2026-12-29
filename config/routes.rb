# frozen_string_literal: true

Rails.application.routes.draw do
  # Rails 8 native health check for Thruster / Docker / Cloud Run / Fly.io / Render
  get "up" => "rails/health#show", as: :rails_health_check

  # Native Rails 8 PWA endpoints (plus .json/.js compatibility aliases)
  get "manifest" => "pwa#manifest", as: :pwa_manifest
  get "manifest.json" => "pwa#manifest", defaults: { format: :json }
  get "service-worker" => "pwa#service_worker", as: :pwa_service_worker
  get "service-worker.js" => "pwa#service_worker", defaults: { format: :js }

  # Rails 8 built-in Authentication & Profile management
  resource :session, only: %i[new create destroy]
  resource :registration, only: %i[create]
  resource :profile, only: %i[update]

  # Mission Control Jobs (restricted to local_node_admin / federation_admin via Admin::JobsBaseController)
  mount MissionControl::Jobs::Engine, at: "/admin/jobs" if defined?(MissionControl::Jobs::Engine)

  # Unified 5-Role PWA Root + Dedicated Role Entrypoints + Cross-PWA Mesh Snapshot
  get "/mesh/state", to: "mesh_state#show", defaults: { format: :json }
  root to: "pwa_portal#index"
  get "/member", to: "pwa_portal#index", defaults: { role: "member" }
  get "/volunteer", to: "pwa_portal#index", defaults: { role: "volunteer" }
  get "/partner", to: "pwa_portal#index", defaults: { role: "nonprofit" }
  get "/nonprofit", to: "pwa_portal#index", defaults: { role: "nonprofit" }
  get "/local_node", to: "pwa_portal#index", defaults: { role: "localnode" }
  get "/localnode", to: "pwa_portal#index", defaults: { role: "localnode" }
  get "/node_admin", to: "pwa_portal#index", defaults: { role: "localnode" }
  get "/federation", to: "pwa_portal#index", defaults: { role: "network" }
  get "/network", to: "pwa_portal#index", defaults: { role: "network" }
  get "/login", to: "pwa_portal#index", defaults: { role: "login" }
  get "/sign_in", to: "pwa_portal#index", defaults: { role: "login" }

  # Role 1: Member Portal APIs (Unconditional Solidarity — Zero Means-Testing)
  namespace :member do
    resources :catalog, only: %i[index]
    resource :ai_assistant, only: [], controller: "ai_assistant" do
      post :chat
      post :generate_paperwork
    end
    resource :care_basket, only: %i[show update], controller: "care_baskets" do
      post :add_item
      delete :remove_item
      post :checkout
    end
    resources :calendar_events, only: %i[index] do
      member do
        post :rsvp
      end
    end
    resources :governance_ballots, only: %i[index] do
      member do
        post :vote
      end
    end
    resources :organizations, only: %i[index show] do
      member do
        post :rate
      end
    end
  end

  # Role 2: Volunteer Courier Portal APIs
  namespace :volunteer do
    resources :routes, only: %i[index show] do
      member do
        get :offline_bundle, defaults: { format: :json }
      end
      resources :route_stops, only: [] do
        member do
          post :confirm_stop
        end
      end
    end
    resources :shifts, only: %i[index] do
      member do
        post :claim_shift
      end
    end
  end

  # Role 3: Partner Non-Profit Portal APIs
  namespace :partner do
    resource :dashboard, only: %i[show], controller: "dashboard"
    resources :batches, only: %i[index show] do
      member do
        post :verify_crates
      end
    end
    resources :surplus_items, only: %i[index create destroy]
    resources :partner_meetings, only: %i[index create destroy]
    resource :organizing_hub, only: %i[show], controller: "organizing_hub" do
      post :create_cohort
      post :charter
    end
  end

  # Role 4: Local Node Admin APIs
  namespace :admin do
    resource :analytics, only: %i[show], controller: "analytics"
    resources :partner_applications, only: %i[index create] do
      member do
        post :approve
        post :suspend
      end
    end
    resources :moderations, only: %i[index] do
      member do
        post :resolve
      end
    end
    resources :local_ballots, only: %i[index create] do
      member do
        post :vote
      end
    end
  end

  # Role 5: Central Hub Federation APIs
  namespace :federation do
    resources :federated_nodes, only: %i[index create]
    resources :inter_node_requests, only: %i[index] do
      member do
        post :dispatch_transfer
      end
    end
    resources :network_proposals, only: %i[index] do
      member do
        post :vote
      end
    end
    get :telemetry, to: "telemetry#show"
  end
end
