# First-time setup, shown when the app has nobody in it yet.
#   Screen 1, the family:
#     1. "You": name, color, avatar (you're automatically a Parent)
#     2. "Your family": "+ Add a kid" / "+ Add a parent" cards
#   Screen 2, chores:
#     3. "Pick your chores": ideas from config/chore_catalog.yml, by
#        schedule and list, plus "Add your own"
class WelcomeController < ApplicationController
  before_action :only_before_setup, only: [:start, :create]
  before_action :only_before_chores, only: [:chores, :create_chores]

  def start
    @user = User.new(role: "parent", color: User::COLORS.first)
    @members = []
  end

  def create
    @user = User.new(person_params(params[:you]).merge(role: "parent", position: 0))
    @members = member_params.each_with_index.map do |attrs, i|
      User.new(attrs.merge(position: i + 1))
    end

    if save_everyone
      session[:user_id] = @user.id # you're "Who's here" from now on
      if Chore.exists?
        redirect_to root_path, notice: "You're all set! Tap a chore when it's done."
      else
        redirect_to welcome_chores_path
      end
    else
      render :start, status: :unprocessable_entity
    end
  end

  # Step 3: pick chores.
  def chores
    @sections = ChoreCatalog.sections
  end

  def create_chores
    picks = Array(params[:chores]).filter_map do |value|
      # "schedule|list|category|name"
      frequency, role, category, name = value.to_s.split("|", 4)
      name = name.to_s.squish
      next unless Chore::FREQUENCIES.key?(frequency) && Chore::LISTS.key?(role)
      next if name.blank? || name.length > 60
      day = params.dig(:weekdays, value).presence&.to_i if frequency == "weekly"
      [frequency, role, name, (day if Chore::WEEKDAYS.key?(day)), category.to_s.squish.first(40).presence]
    end.uniq { |frequency, role, name, _, _| [frequency, role, name.downcase] }

    if picks.empty?
      @sections = ChoreCatalog.sections
      @error = "Pick at least one chore to get started. You can change them later."
      return render :chores, status: :unprocessable_entity
    end

    library_points = ChoreCatalog.rows.to_h { |r| [[r[:frequency], r[:role], r[:name].downcase], r[:points]] }
    Chore.transaction do
      picks.group_by { |frequency, role, _| [frequency, role] }.each_value do |rows|
        rows.each_with_index do |(frequency, role, name, weekday, category), i|
          Chore.find_or_create_by!(frequency: frequency, role: role, name: name) do |chore|
            chore.display_order = i + 1
            chore.weekday = weekday
            chore.category = category
            chore.source = category ? "library" : "personal" # "Add your own" chores have no category
            chore.default_points = library_points[[frequency, role, name.downcase]]
          end
        end
      end
    end
    redirect_to root_path, notice: "You're all set with #{picks.size} chores! Tap a chore when it's done."
  end

  private

  # Saves you and everyone you added together: all or nothing.
  def save_everyone
    people = [@user, *@members]
    valid = people.map(&:valid?).all? # check everyone, so every problem shows at once

    # Two people with the same name in this form (the database check only
    # sees people who are already saved).
    people.group_by { |p| p.name.to_s.downcase }.each do |name, same|
      next if name.blank? || same.size < 2
      same.drop(1).each { |p| p.errors.add(:name, "is used twice") }
      valid = false
    end
    return false unless valid

    User.transaction { people.each(&:save!) }
    true
  rescue ActiveRecord::RecordInvalid
    false
  end

  def person_params(raw)
    return {} if raw.blank?
    raw.permit(:name, :color, :avatar).to_h
  end

  # members[0][role], members[0][name], ... from the "+ Add" cards.
  def member_params
    raw = params[:members]
    return [] if raw.blank?
    raw.values.map do |member|
      person_params(member).merge(role: member[:role] == "parent" ? "parent" : "child")
    end
  end

  # The family screen is only for a brand-new app with nobody in it.
  def only_before_setup
    redirect_to root_path if User.active.exists?
  end

  # The chores screen is for a parent, before any chores exist.
  def only_before_chores
    redirect_to root_path unless current_user&.parent? && !Chore.exists?
  end
end
