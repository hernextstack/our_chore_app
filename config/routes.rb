Rails.application.routes.draw do
  root "chores#index"

  resources :chores, only: [:index, :new, :create, :edit, :update, :destroy] do
    patch :toggle, on: :member  # tap a chore on the board: done / not done
    post :favorite, on: :member # star / unstar a chore (for whoever is picked)
    patch :reset, on: :collection
    get :all, on: :collection # /chores/all: every chore and who has done it
    patch :day, on: :member   # set which day a weekly chore is due
  end

  get "dashboard", to: "dashboard#show", as: :dashboard
  get "library", to: "library#index", as: :library
  post "library/add", to: "library#add", as: :library_add
  post "library/remove", to: "library#remove", as: :library_remove
  post "library/favorite", to: "library#favorite", as: :library_favorite

  # The "Family" page lives at /family
  resources :users, path: "family", only: [:index, :new, :create, :edit, :update, :destroy] do
    member do
      patch :archive # hide from the chore board, keep history
      patch :restore # bring an archived person back
    end
  end

  post "whos-here", to: "whos_here#create", as: :whos_here
  delete "whos-here", to: "whos_here#destroy"            # "End session"
  patch "theme", to: "themes#update", as: :theme
  patch "points-settings", to: "points_settings#update", as: :points_settings

  # First-time setup (shown when nobody has been added yet)
  get  "welcome", to: "welcome#start", as: :welcome
  post "welcome", to: "welcome#create"
  get  "welcome/chores", to: "welcome#chores", as: :welcome_chores
  post "welcome/chores", to: "welcome#create_chores"
end
