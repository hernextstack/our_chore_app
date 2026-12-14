class ChoresController < ApplicationController
  # Brand-new app with nobody in it? Start with the welcome flow.
  before_action -> { redirect_to welcome_path unless User.active.exists? }, only: :index
  # Family is set up but no chores yet? A parent finishes setup by picking chores.
  before_action -> { redirect_to welcome_chores_path if current_user&.parent? && !Chore.exists? }, only: :index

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

  # Set which day a weekly chore is due (parents only), from the All chores page.
  def day
    chore = Chore.find(params[:id])
    if current_user&.parent? && chore.frequency == "weekly"
      day = params[:weekday].presence&.to_i
      chore.update(weekday: day) if day.nil? || Chore::WEEKDAYS.key?(day)
    end
    redirect_back fallback_location: all_chores_path, status: :see_other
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
        list = chores.select { |chore| chore.frequency == frequency && chore.role == role }
        # Weekly chores go in day order (Sunday first), "any day" chores last.
        frequency == "weekly" ? list.sort_by.with_index { |chore, i| [chore.weekday || 7, i] } : list
      end
    end
    @last_done = ChoreCompletion
      .select("DISTINCT ON (chore_id) chore_completions.*")
      .order(:chore_id, completed_at: :desc)
      .includes(:user)
      .index_by(&:chore_id)
  end
end
