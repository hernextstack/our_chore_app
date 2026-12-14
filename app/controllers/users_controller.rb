# The "Family" page: add people, change their name, role and color, and
# archive, restore or delete them.
class UsersController < ApplicationController
  before_action :require_parent
  before_action :set_user, only: [:edit, :update, :destroy, :archive, :restore]

  def index
    @users = User.active.to_a
    @archived_users = User.archived.to_a
    @done_counts = ChoreCompletion.group(:user_id).count
    @points_by_user = ChoreCompletion.group(:user_id).sum(:points)
  end

  def new
    @user = User.new(role: User.active.exists?(role: "parent") ? "child" : "parent", color: User.next_color)
  end

  def create
    @user = User.new(user_params)
    @user.position = User.next_position

    @user.save!
    # Setting up for the first time? The first parent is picked automatically.
    session[:user_id] = @user.id if current_user.nil? && @user.parent?
    redirect_after_save users_path, notice: "#{@user.name} was added."
  rescue ActiveRecord::RecordInvalid
    render :new, status: :unprocessable_entity
  end

  def edit
    @history_count = @user.chore_completions.count
  end

  def update
    User.transaction do
      @user.update!(user_params)
      share_pin_with_other_parents if params[:pin_for_all_parents] == "1"
    end
    redirect_after_save users_path, notice: "#{@user.name} was saved."
  rescue ActiveRecord::RecordInvalid
    @history_count = @user.chore_completions.count
    render :edit, status: :unprocessable_entity
  end

  # Archive: hide from the chore board and "Who's here?", keep their history.
  def archive
    return if refuse_only_parent("archived")

    @user.archive!
    leave_family_page("#{@user.name} was archived. Their chore history is kept.")
  end

  def restore
    @user.restore!
    redirect_after_save users_path, notice: "#{@user.name} is back on the chore board."
  end

  # Delete: remove the person and ALL of their chore history for good.
  # (`dependent: :destroy` on User, plus ON DELETE CASCADE in Postgres.)
  def destroy
    return if refuse_only_parent("deleted")

    @user.destroy!
    leave_family_page("#{@user.name} was deleted, along with their chore history.")
  end

  private

  def set_user
    @user = User.find(params[:id])
  end

  def user_params
    params.require(:user).permit(:name, :role, :color, :avatar, :pin_locked, :pin, :pin_confirmation,
                                 :weekly_goal, :monthly_goal, :yearly_goal)
  end

  # "Use this PIN for all parents": every other parent gets the same lock and PIN.
  def share_pin_with_other_parents
    return unless @user.pin_required? && @user.pin.present?
    User.active.where(role: "parent").where.not(id: @user.id).find_each do |parent|
      parent.update!(pin_locked: true, pin: @user.pin, pin_confirmation: @user.pin)
    end
  end

  def require_parent
    return if can_manage_family?

    redirect_to root_path,
                alert: "Only parents can manage the family. Pick a parent under “Who's checking things off?” first."
  end

  # The family always needs one active parent who can manage it.
  def refuse_only_parent(action)
    return false unless @user.only_parent?

    redirect_after_save users_path,
                        alert: "#{@user.name} is the only parent and can't be #{action}. Add another parent first."
    true
  end

  # If you archived or deleted yourself, "Who's here?" is cleared and you go
  # back to the chores page; otherwise back to the family list.
  def leave_family_page(message)
    if @user.id == session[:user_id]
      session.delete(:user_id)
      redirect_after_save root_path, notice: message
    else
      redirect_after_save users_path, notice: message
    end
  end
end
