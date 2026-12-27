Rails.application.routes.draw do
  root "movies#index"

  get "up" => "rails/health#show", as: :rails_health_check

  resources :movies
  resources :studios

  resources :showtimes do
    member do
      post :generate_seats
      get :select_seats
    end
  end

  resources :bookings, only: [ :index, :show, :create ] do
    member do
      get :payment
      post :cancel
    end
  end

  resources :payments, only: [ :index, :show, :create ]

  # Webhook Midtrans (tanpa login, diverifikasi lewat signature_key)
  post "/midtrans/notification", to: "midtrans#notification", as: :midtrans_notification

  get "/register", to: "registrations#new"
  post "/register", to: "registrations#create"

  get "/login", to: "sessions#new"
  post "/login", to: "sessions#create"
  delete "/logout", to: "sessions#destroy"

  get "/profile", to: "profiles#show"
  get "/admin", to: "admin#dashboard"
  get "/admin/movies", to: "admin#movies"
end
