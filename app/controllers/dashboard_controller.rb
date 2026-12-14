# The Dashboard: graphs built from the chore history (chore_completions).
#   - Which chores get done the most
#   - Who in the family does the most
#   - Chores done per month, for the last 12 months
class DashboardController < ApplicationController
  TOP_PER_SCHEDULE = 5
  MONTHS = 12

  def show
    @total = ChoreCompletion.count

    # Most-done chores
    chore_counts = ChoreCompletion.group(:chore_id).count
    chores = Chore.where(id: chore_counts.keys).index_by(&:id)
    ranked = chore_counts.map { |id, count| [chores[id], count] }
                         .sort_by { |chore, count| [-count, chore.display_order.to_i, chore.id] }
    # One small graph per schedule (daily / weekly / monthly), since daily
    # chores would otherwise crowd out everything else.
    @by_chore = Chore::FREQUENCIES.keys.filter_map do |frequency|
      rows = ranked.select { |chore, _| chore.frequency == frequency }
      next if rows.empty?
      { frequency: frequency, rows: rows.first(TOP_PER_SCHEDULE), more: [rows.size - TOP_PER_SCHEDULE, 0].max }
    end

    # Who does the most (archived people included: their history is kept)
    person_counts = ChoreCompletion.group(:user_id).count
    people = User.where(id: person_counts.keys).index_by(&:id)
    @by_person = person_counts.map { |id, count| [people[id], count] }
                              .sort_by { |user, count| [-count, user.position.to_i] }
    @top_chore_for = ChoreCompletion.group(:user_id, :chore_id).count
                                    .group_by { |(user_id, _), _| user_id }
                                    .transform_values { |rows| chores[rows.max_by(&:last).first.last] }

    # Per month, last 12 months (in the app's time zone)
    first_month = Date.current.beginning_of_month.months_ago(MONTHS - 1)
    rows = ChoreCompletion.where(completed_at: first_month.in_time_zone..)
                          .pluck(:completed_at, :user_id)
    by_month = rows.group_by { |time, _| time.in_time_zone.to_date.beginning_of_month }
    @by_month = (0...MONTHS).map do |i|
      month = first_month.months_since(i)
      month_rows = by_month[month] || []
      { month: month, total: month_rows.size, by_person: month_rows.map(&:last).tally }
    end
    @people = people
  end
end
