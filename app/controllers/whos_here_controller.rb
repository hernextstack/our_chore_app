# Handles the "Who's here?" picker at the top of the page.
class WhosHereController < ApplicationController
  def create
    user = User.active.find(params[:user_id])
    session[:user_id] = user.id
    redirect_to root_path
  end
end
