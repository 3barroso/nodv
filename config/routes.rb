Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  root "static#home"

  get "home" => "static#home", as: :home

  resource :session
  resources :passwords, param: :token

  resources :organizations, only: [ :index, :show ], param: :slug
  resources :phases, only: [ :index, :show ]
  resources :resources, only: [ :index, :show ] do
    get :pdf, on: :member
  end

  resources :authors, only: [ :show ]

  get "/invitations/:token", to: "org_invitations#show", as: :org_invitation
  post "/invitations/:token/accept", to: "org_invitations#accept", as: :accept_org_invitation

  namespace :admin do
    resources :organizations, only: [ :create, :destroy, :edit, :new, :update ] do
      post :preview, on: :member
    end

    resources :phases, only: [ :index, :create, :destroy, :edit, :new, :update ] do
      member do
        patch :move_up
        patch :move_down
      end
    end
    resources :resources, only: [ :create, :destroy, :edit, :index, :new, :update ] do
      post :preview, on: :collection
    end

    resources :authors
    resources :users
  end

  resources :organizations, only: [], path: "", param: :slug do
    get "join", on: :member, to: "user_requests#new", as: :join
    post "join", on: :member, to: "user_requests#create"
    get "members", on: :member, to: "organizations#members", as: :members
    get "phases", on: :member, to: "organizations#phases", as: :phases
    get "phases/:phase_id", on: :member, to: "phases#show", as: :phase_detail
    get "resources", on: :member, to: "organizations#resources", as: :resources
    resources :admin_resources, path: "admin/resources", controller: "admin/resources", only: [ :index, :new, :create, :edit, :update ]
    resources :user_requests, controller: "organization_user_requests", only: [ :index, :show, :update ], shallow: true
    resources :invitations, controller: "org_invitations", only: [ :index, :create, :destroy ], shallow: true
  end

  get "/:slug", to: "organizations#show", as: :organization_root
end
