class ChoresController < ApplicationController
  # Brand-new app with nobody in it? Start with the welcome flow.
  before_action -> { redirect_to welcome_path unless User.active.exists? }, only: :index

  def index
    load_board
  end

  # "All chores": every chore, and everyone who has ever completed it.
  def all
    @users = User.all.to_a
    @chores_by_frequency = Chore.includes(current_completion: :user).group_by(&:frequency)
    @history = ChoreCompletion.includes(:user).order(completed_at: :desc).group_by(&:chore_id)
  end

  # Each chore button says what it wants: done=true (check it off) or
  # done=false (undo). That way a tap on an out-of-date screen can't undo
  # someone else's finished chore by accident.
  def update
    chore = Chore.find(params[:id])

    if current_user
      if params[:done] == "true"
        chore.complete!(current_user) if current_user.can_complete?(chore)
      elsif params[:done] == "false"
        chore.undo! if chore.done? && current_user.can_undo?(chore)
      end
    end

    refresh_board
  end

  # "Start fresh" unchecks every chore in one section (history is kept).
  # Parents only.
  def reset
    if current_user&.parent? && Chore::FREQUENCIES.key?(params[:frequency])
      Chore.reset!(params[:frequency])
    end
    refresh_board
  end

  private

  def refresh_board
    load_board
    respond_to do |format|
      format.turbo_stream { render :update }
      format.html { redirect_to root_path }
    end
  end

  # Which tab is showing: "daily", "weekly" or "monthly". Picking a tab
  # (?period=weekly) is remembered on this device, so checking off a chore
  # or reloading the page stays on the same tab.
  def current_period
    session[:period] = params[:period] if Chore::FREQUENCIES.key?(params[:period])
    Chore::FREQUENCIES.key?(session[:period]) ? session[:period] : Chore::FREQUENCIES.keys.first
  end

  # Kids see only the Kid list and parents only the Parent list.
  # Before anyone picks who they are, both lists show (locked).
  def visible_lists
    current_user ? [current_user.role] : Chore::LISTS.keys
  end

  # @period    – the tab that's showing
  # @users     – everyone in the family, for colors and the "Who's here?" picker
  # @board     – { "daily" => { "parent" => [chores], "child" => [chores] }, ... }
  # @last_done – { chore_id => most recent ChoreCompletion }, for "Last done ..."
  def load_board
    @period = current_period
    @users = User.active.to_a
    chores = Chore.includes(current_completion: :user).to_a
    @board = Chore::FREQUENCIES.keys.index_with do |frequency|
      visible_lists.index_with do |role|
        chores.select { |chore| chore.frequency == frequency && chore.role == role }
      end
    end
    @last_done = ChoreCompletion
      .select("DISTINCT ON (chore_id) chore_completions.*")
      .order(:chore_id, completed_at: :desc)
      .includes(:user)
      .index_by(&:chore_id)
  end
end
