# First-time setup, shown when the app has nobody in it yet:
#   1. "Let's start with you": name, color, avatar (you're a Parent)
#   2. "Want to add more people?": Yes / No
#   3. "Parent or kid?" then name, color, avatar, and back to step 2
class WelcomeController < ApplicationController
  before_action :only_before_setup, only: [:start, :create_first]
  before_action :require_parent, except: [:start, :create_first]

  # Step 1
  def start
    @user = User.new(role: "parent", color: User.next_color)
  end

  def create_first
    @user = User.new(person_params.merge(role: "parent", position: User.next_position))
    if @user.save
      session[:user_id] = @user.id # you're "Who's here" from now on
      redirect_to welcome_more_path
    else
      render :start, status: :unprocessable_entity
    end
  end

  # Step 2
  def more
    @users = User.active.to_a
  end

  # Step 3a
  def choose
  end

  # Step 3b
  def new_person
    @user = User.new(role: role_from_url, color: User.next_color)
  end

  def create_person
    @user = User.new(person_params.merge(role: role_from_url, position: User.next_position))
    if @user.save
      redirect_to welcome_more_path, notice: "#{@user.name} was added."
    else
      render :new_person, status: :unprocessable_entity
    end
  end

  def done
    redirect_to root_path, notice: "You're all set! Tap a chore when it's done."
  end

  private

  # The web address says /welcome/add/parent or /welcome/add/kid.
  def role_from_url
    params[:role] == "parent" ? "parent" : "child"
  end

  def person_params
    params.require(:user).permit(:name, :color, :avatar)
  end

  # Step 1 is only for a brand-new app with nobody in it.
  def only_before_setup
    redirect_to root_path if User.active.exists?
  end

  def require_parent
    redirect_to root_path unless current_user&.parent?
  end
end
