module ChoresHelper
  # Colors for the two lists. (Each person's color is saved on them; see
  # User::COLORS.)
  LIST_COLORS = { "parent" => "list-parent", "child" => "list-child" }.freeze

  def list_color(role)
    LIST_COLORS.fetch(role)
  end

  # The ☆/★ button. Only shown when someone is picked; each person has
  # their own stars. from: "board" refreshes just the board.
  def star_button(chore, from: nil)
    return unless current_user
    starred = @favorite_ids&.include?(chore.id)
    label = starred ? "Remove #{chore.name} from #{current_user.name}'s favorites" : "Star #{chore.name} as one of #{current_user.name}'s favorites"
    button_to favorite_chore_path(chore, from: from), method: :post,
              class: "star-btn#{" is-starred" if starred}", title: (starred ? "Favorite" : "Make a favorite"),
              aria: { label: label, pressed: starred }, form: { class: "star-form" } do
      tag.span(starred ? "\u2605" : "\u2606", "aria-hidden": "true")
    end
  end

  def percent_done(chores)
    return 0 if chores.empty?
    (chores.count(&:done?) * 100.0 / chores.size).round
  end

  # "today", "yesterday", or a short date like "Sat, Dec 12".
  def friendly_day(time)
    date = time.in_time_zone.to_date
    if date == Date.current then "today"
    elsif date == Date.yesterday then "yesterday"
    else date.strftime("%a, %b %-d")
    end
  end

  # A short date like "Sun, Dec 13" (with the year if it isn't this year).
  def short_date(time)
    date = time.in_time_zone.to_date
    date.year == Date.current.year ? date.strftime("%a, %b %-d") : date.strftime("%a, %b %-d, %Y")
  end

  # Why the chore buttons on a list can't be tapped right now (or nil if they can).
  def list_locked_reason(role)
    if current_user.nil?
      "Pick who you are above to start checking things off."
    elsif !current_user.parent? && current_user.role != role
      "Only parents can check these off."
    end
  end
end
