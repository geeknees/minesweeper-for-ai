# ABOUTME: Defines HTTP routes for the Minesweeper API and UI.
# ABOUTME: Exposes public spectator pages and authenticated actions.
Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "users#new"

  post "/users", to: "users#create"
  get "/users/:slug/token", to: "users#token", as: :user_token
  get "/users/:slug/games", to: "users#games", as: :user_games
  post "/users/:slug/start", to: "users#start"

  get "/games/:public_id", to: "games#show", as: :game
  get "/games/:public_id/state", to: "games#state"
  post "/games/:public_id/open", to: "games#open"
  post "/games/:public_id/flag", to: "games#flag"
  post "/games/:public_id/chord", to: "games#chord"
  post "/games/:public_id/end", to: "games#end"
end
