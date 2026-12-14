# The Chore library: every chore that comes with the app (from
# config/chore_catalog.yml), plus the family's own Personal chores.
#   - Filter by type, list, schedule and category; search by name
#   - Sort by type, chore, list, or whether it's already in your chores
#   - Parents can add a library chore to the family's chores, or remove it
#
#   /library?type=personal&role=child&frequency=weekly&category=Bathroom&q=clean&sort=name&dir=asc
class LibraryController < ApplicationController
  SORTS = %w[type name role added].freeze
  VIEW_PARAMS = %i[type role frequency category q sort dir].freeze

  # The Library is for parents (PIN-protected when a parent is locked).
  # Others see a "for parents" page where a parent can unlock it.
  before_action do
    next if can_manage_family?
    if request.get?
      @parents = User.active.where(role: "parent")
      render :locked
    else
      redirect_to library_path, alert: "The chore library is for parents."
    end
  end

  def index
    load_rows
  end

  # "+ Add": put one library chore on the family's chore board (parents only).
  def add
    row = library_row
    if current_user&.parent? && row && family_chores(row).none? && !name_taken?(row)
      Chore.create!(
        name: row[:name], role: row[:role], frequency: row[:frequency], category: row[:category],
        source: "library", default_points: row[:points],
        display_order: (Chore.where(role: row[:role], frequency: row[:frequency]).maximum(:display_order) || 0) + 1
      )
    end
    respond_with_row(row)
  end

  # "Remove": take a library chore off the family's chore board (parents only).
  # Its history goes with it; the page asks first.
  def remove
    row = library_row
    family_chores(row).destroy_all if current_user&.parent? && row
    respond_with_row(row)
  end

  # ☆ / ★: star or unstar a chore on your board, for whoever is picked.
  def favorite
    chore = Chore.find(params[:chore_id])
    if current_user
      star = current_user.favorites.find_by(chore: chore)
      star ? star.destroy : current_user.favorites.create!(chore: chore)
    end
    @favorite_ids = nil # reload stars after the change
    load_rows
    @row = @all_rows.find { |r| r[:chore_id] == chore.id }
    respond_to do |format|
      format.turbo_stream { @row ? render(:update_row) : head(:no_content) }
      format.html { redirect_to library_path(params.permit(*VIEW_PARAMS)), status: :see_other }
    end
  end

  private

  # The library chore named in the request (chore_name / chore_role / chore_frequency).
  def library_row
    ChoreCatalog.rows.find do |r|
      r[:name] == params[:chore_name] && r[:role] == params[:chore_role] && r[:frequency] == params[:chore_frequency]
    end
  end

  # The family's library chores matching a library row (same list and
  # schedule; capital letters don't matter). Personal chores are never
  # touched from the Library page.
  def family_chores(row)
    Chore.where(source: "library", role: row[:role], frequency: row[:frequency])
         .where("lower(name) = ?", row[:name].downcase)
  end

  # A personal chore with the same name already on that list and schedule.
  def name_taken?(row)
    Chore.where(role: row[:role], frequency: row[:frequency]).where("lower(name) = ?", row[:name].downcase).exists?
  end

  # Update just that row and the count line (or, without JavaScript, go back
  # to the same view of the library).
  def respond_with_row(row)
    load_rows
    @row = @all_rows.find do |r|
      r[:type] == "library" && r.values_at(:name, :role, :frequency) == row&.values_at(:name, :role, :frequency)
    end
    respond_to do |format|
      format.turbo_stream { @row ? render(:update_row) : head(:no_content) }
      format.html { redirect_to library_path(params.permit(*VIEW_PARAMS)), status: :see_other }
    end
  end

  # Builds @rows (filtered and sorted), @categories and the counts from the
  # page's filters.
  def load_rows
    @type = params[:type].presence_in(Chore::SOURCES.keys)
    @role = params[:role].presence_in(Chore::LISTS.keys)
    @frequency = params[:frequency].presence_in(Chore::FREQUENCIES.keys)
    @query = params[:q].to_s.squish.first(60)
    @sort = params[:sort].presence_in(SORTS) || "name"
    @dir = params[:dir] == "desc" ? "desc" : "asc"

    # The family's library chores, keyed like library rows, with how many
    # times each has been done (shown when removing).
    times_done_by_id = Chore.left_joins(:completions).group(:id).count("chore_completions.id")
    yours = {} # [name, list, schedule] => { chore_id:, times_done: }
    Chore.where(source: "library").find_each do |chore|
      key = [chore.name.to_s.squish.downcase, chore.role, chore.frequency]
      yours[key] ||= { chore_id: chore.id, times_done: 0 }
      yours[key][:times_done] += times_done_by_id[chore.id].to_i
    end
    settings = points_settings
    family_chores = Chore.where(id: yours.values.map { _1[:chore_id] }).index_by(&:id)
    library_rows = ChoreCatalog.rows.map do |row|
      mine = yours[[row[:name].downcase, row[:role], row[:frequency]]]
      worth = if mine && family_chores[mine[:chore_id]] then family_chores[mine[:chore_id]].effective_points(settings)
              elsif settings.by_schedule? then settings.points_for(row[:frequency])
              else row[:points] || settings.points_for(row[:frequency])
              end
      row.merge(type: "library", added: mine.present?, chore_id: mine&.dig(:chore_id),
                times_done: mine&.dig(:times_done).to_i, worth: worth)
    end

    # The family's own Personal chores, shown alongside the library.
    personal_rows = Chore.where(source: "personal").map do |chore|
      { type: "personal", name: chore.name, category: chore.category, role: chore.role,
        frequency: chore.frequency, popular: false, added: true, chore_id: chore.id,
        times_done: times_done_by_id[chore.id].to_i, worth: chore.effective_points(settings) }
    end

    @all_rows = (library_rows + personal_rows).map do |row|
      row.merge(favorite: row[:chore_id].present? && favorite_ids.include?(row[:chore_id]))
    end
    @total = @all_rows.size
    @fav_only = favorites_only?(:library)
    @categories = @all_rows.filter_map { _1[:category] }.uniq.sort_by(&:downcase)
    @category = params[:category].presence_in(@categories)

    rows = @all_rows
    rows = rows.select { |row| row[:favorite] } if @fav_only
    rows = rows.select { |row| row[:type] == @type } if @type
    rows = rows.select { |row| row[:role] == @role } if @role
    rows = rows.select { |row| row[:frequency] == @frequency } if @frequency
    rows = rows.select { |row| row[:category] == @category } if @category
    rows = rows.select { |row| row[:name].downcase.include?(@query.downcase) } if @query.present?

    # Lists sort Parent then Kid (not alphabetically). Ties fall back to the
    # chore name, then schedule order.
    frequency_order = Chore::FREQUENCIES.keys
    role_order = Chore::LISTS.keys
    primary = lambda do |row|
      case @sort
      when "type" then row[:type] == "library" ? 0 : 1 # Library first, then Personal
      when "role" then role_order.index(row[:role])
      when "added" then row[:added] ? 0 : 1 # already in your chores first
      else row[:name].downcase
      end
    end
    tiebreak = ->(row) { [row[:name].downcase, frequency_order.index(row[:frequency]), role_order.index(row[:role])] }

    # Only the chosen column flips for "desc"; ties stay A-Z.
    @rows = rows.sort do |a, b|
      order = primary.call(a) <=> primary.call(b)
      order = -order if @dir == "desc"
      order.zero? ? tiebreak.call(a) <=> tiebreak.call(b) : order
    end
  end
end
