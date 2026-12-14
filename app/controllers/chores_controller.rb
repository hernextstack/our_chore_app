class ChoresController < ApplicationController
  # Brand-new app with nobody in it? Start with the welcome flow.
  before_action -> { redirect_to welcome_path unless User.active.exists? }, only: :index
  # Family is set up but no chores yet? A parent finishes setup by picking chores.
  before_action -> { redirect_to welcome_chores_path if current_user&.parent? && !Chore.exists? }, only: :index
  # Adding, editing and deleting chores is for parents.
  before_action :require_parent, only: [:new, :create, :edit, :update, :destroy]
  before_action :set_chore, only: [:edit, :update, :destroy]

  def index
    load_board
  end

  # A new personal chore. With ?from_name=&from_role=&from_frequency= it starts
  # as a copy of that library chore ("Edit a copy" on the Library page).
  def new
    template = ChoreCatalog.rows.find do |row|
      row[:name] == params[:from_name] && row[:role] == params[:from_role] && row[:frequency] == params[:from_frequency]
    end
    @from_library = template.present?
    @chore = Chore.new(
      name: template&.dig(:name), role: template&.dig(:role) || "child",
      frequency: template&.dig(:frequency) || "daily", category: template&.dig(:category),
      default_points: template&.dig(:points)
    )
  end

  # save! raises if something's wrong (e.g. the name is already on that
  # list); the rescue shows the form again with the problem spelled out.
  def create
    @chore = Chore.new(chore_params.merge(source: "personal"))
    @chore.display_order = next_display_order(@chore)
    @chore.save!
    redirect_after_save return_path, notice: "\u201C#{@chore.name}\u201D was added to the #{Chore::LISTS[@chore.role]}."
  rescue ActiveRecord::RecordInvalid
    @from_library = params[:from_library] == "1"
    @duplicate = find_duplicate(@chore)
    render :new, status: :unprocessable_entity
  end

  def edit
    @history_count = @chore.completions.count
  end

  # Editing a Personal chore just updates it.
  # Editing a Library chore's name, list, schedule or category creates a NEW
  # Personal chore with those changes; the Library chore stays exactly as it
  # was (history included). Changing only its day updates it in place.
  def update
    @chore.assign_attributes(chore_params)
    return save_as_personal_copy if @chore.library? && (@chore.changed & Chore::DEFINING_FIELDS).any?

    @chore.display_order = next_display_order(@chore) if @chore.role_changed? || @chore.frequency_changed?
    @chore.save!
    redirect_after_save return_path, notice: "\u201C#{@chore.name}\u201D was saved."
  rescue ActiveRecord::RecordInvalid
    @history_count = @chore.completions.count
    @duplicate = find_duplicate(@chore)
    render :edit, status: :unprocessable_entity
  end

  # Deletes the chore and its history (the page asks first).
  def destroy
    @chore.destroy!
    redirect_after_save return_path, notice: "\u201C#{@chore.name}\u201D was deleted."
  end

  # "All chores": every chore, and everyone who has ever completed it.
  # Sort choices on the All chores page (within each schedule section).
  ALL_SORTS = {
    "board"    => "Board order",
    "name"     => "Name A\u2013Z",
    "library"  => "Library first",
    "personal" => "Personal first"
  }.freeze

  def all
    @users = User.all.to_a
    @sort = params[:sort].presence_in(ALL_SORTS.keys) || "board"
    @fav_only = favorites_only?(:all)
    chores = Chore.includes(current_completion: :user).to_a
    chores = chores.select { |chore| favorite_ids.include?(chore.id) } if @fav_only
    chores =
      case @sort
      when "name"     then chores.sort_by { |c| c.name.downcase }
      when "library"  then chores.sort_by.with_index { |c, i| [c.library? ? 0 : 1, i] }
      when "personal" then chores.sort_by.with_index { |c, i| [c.library? ? 1 : 0, i] }
      else chores # board order
      end
    @chores_by_frequency = chores.group_by(&:frequency)
    @favorite_ids = favorite_ids
    @history = ChoreCompletion.includes(:user).order(completed_at: :desc).group_by(&:chore_id)
  end

  # Each chore button says what it wants: done=true (check it off) or
  # done=false (undo). That way a tap on an out-of-date screen can't undo
  # someone else's finished chore by accident.
  def toggle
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

  # The star: whoever is picked stars or unstars this chore for themselves.
  def favorite
    chore = Chore.find(params[:id])
    if current_user
      star = current_user.favorites.find_by(chore: chore)
      star ? star.destroy : current_user.favorites.create!(chore: chore)
    end

    if params[:from] == "board"
      refresh_board
    else
      redirect_back fallback_location: all_chores_path, status: :see_other
    end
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

  # Where to go after saving, cancelling or deleting: the page you came from
  # (passed along as ?return_to=/library?...), or All chores. Only paths on
  # this site are allowed.
  def return_path
    path = params[:return_to].to_s
    path.start_with?("/") && !path.start_with?("//") ? path : all_chores_path
  end
  helper_method :return_path

  def require_parent
    return if current_user&.parent?
    redirect_to all_chores_path, alert: "Only parents can add or change chores."
  end

  def set_chore
    @chore = Chore.find(params[:id])
  end

  def chore_params
    params.require(:chore).permit(:name, :role, :frequency, :weekday, :category, :points, :default_points)
  end

  # Part of update: make a new Personal chore from the edited Library chore,
  # and leave the Library chore untouched.
  def save_as_personal_copy
    library_name = @chore.name_was
    copy = Chore.new(@chore.attributes.slice("name", "role", "frequency", "category", "weekday", "points", "default_points").merge(source: "personal"))
    copy.display_order = next_display_order(copy)

    if copy.save
      redirect_after_save return_path,
                  notice: "Saved as your own chore \u201C#{copy.name}\u201D. The library chore \u201C#{library_name}\u201D is unchanged."
    else
      # Show the problem on this edit form, e.g. the name is still the same as
      # the library chore's on the same list and schedule.
      same_as_original = copy.name.casecmp?(library_name) && !@chore.role_changed? && !@chore.frequency_changed?
      copy.errors.each do |error|
        message = same_as_original && error.attribute == :name ? "needs to be different from the library chore's to make your own version" : error.message
        @chore.errors.add(error.attribute, message)
      end
      @history_count = @chore.completions.count
      @duplicate = find_duplicate(@chore) unless same_as_original
      render :edit, status: :unprocessable_entity
    end
  end

  # When the name is already taken, the chore that has it (so the form can
  # link straight to it).
  def find_duplicate(chore)
    return if chore.errors[:name].none? || chore.name.blank?
    Chore.where(role: chore.role, frequency: chore.frequency)
         .where("lower(name) = ?", chore.name.downcase).where.not(id: chore.id).first
  end

  # New and moved chores go to the end of their list.
  def next_display_order(chore)
    (Chore.where(role: chore.role, frequency: chore.frequency).where.not(id: chore.id).maximum(:display_order) || 0) + 1
  end

  def refresh_board
    load_board
    respond_to do |format|
      format.turbo_stream { render :board }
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
    @favorite_ids = favorite_ids
    @points_by_user = ChoreCompletion.group(:user_id).sum(:points)
    @goal_points = FamilySetting::GOAL_PERIODS.keys.index_with { |period| FamilySetting.points_in(period) }
    @period = current_period
    @users = User.active.to_a
    @fav_only = favorites_only?(:board)
    chores = Chore.includes(current_completion: :user).to_a
    chores = chores.select { |chore| @favorite_ids.include?(chore.id) } if @fav_only
    @board = Chore::FREQUENCIES.keys.index_with do |frequency|
      visible_lists.index_with do |role|
        list = chores.select { |chore| chore.frequency == frequency && chore.role == role }
        # Weekly chores go in day order (Sunday first), "any day" chores last.
        list = list.sort_by.with_index { |chore, i| [chore.weekday || 7, i] } if frequency == "weekly"
        # Your starred chores come first.
        list.sort_by.with_index { |chore, i| [@favorite_ids.include?(chore.id) ? 0 : 1, i] }
      end
    end
    # The most recent completion of each chore (works on any database).
    latest = ChoreCompletion.group(:chore_id).maximum(:completed_at)
    @last_done = ChoreCompletion
      .where(chore_id: latest.keys, completed_at: latest.values)
      .includes(:user)
      .order(:completed_at)
      .index_by(&:chore_id)
      .select { |chore_id, completion| completion.completed_at == latest[chore_id] }
  end
end
