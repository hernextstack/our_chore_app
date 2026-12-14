Rails.application.routes.draw do
  root "chores#index"

  resources :chores, only: [:index, :update] do
    patch :reset, on: :collection
    get :all, on: :collection # /chores/all: every chore and who has done it
  end

  get "dashboard", to: "dashboard#show", as: :dashboard

  # The "Family" page lives at /family
  resources :users, path: "family", only: [:index, :new, :create, :edit, :update, :destroy] do
    member do
      patch :archive # hide from the chore board, keep history
      patch :restore # bring an archived person back
    end
  end

  post "whos-here", to: "whos_here#create", as: :whos_here
  patch "theme", to: "themes#update", as: :theme

  # First-time setup (shown when nobody has been added yet)
  get  "welcome",           to: "welcome#start",         as: :welcome
  post "welcome",           to: "welcome#create_first"
  get  "welcome/more",      to: "welcome#more",          as: :welcome_more
  get  "welcome/add",       to: "welcome#choose",        as: :welcome_add
  get  "welcome/add/:role", to: "welcome#new_person",    as: :welcome_person, constraints: { role: /parent|kid/ }
  post "welcome/add/:role", to: "welcome#create_person", constraints: { role: /parent|kid/ }
  get  "welcome/done",      to: "welcome#done",          as: :welcome_done
end
