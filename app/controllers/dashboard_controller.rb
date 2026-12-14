# The Dashboard: graphs built from the chore history (chore_completions).
#   - Chores done over time (per day, month or year, depending on the range)
#   - Which chores get done the most
#   - Who in the family does the most
# Filters (remembered on this device): time range, ★ Favorites, Bars / Pie.
class DashboardController < ApplicationController
  TOP_PER_SCHEDULE = 5

  CHART_STYLES = { "bars" => "Bars", "pie" => "Pie" }.freeze

  TIME_RANGES = {
    "all"       => "All time",
    "today"     => "Today",
    "week"      => "This week",
    "month"     => "This month",
    "year"      => "This year",
    "past_year" => "Past year",
    "custom"    => "Choose dates…"
  }.freeze

  def show
    build_leaderboard

    # Bars or Pie, remembered on this device.
    session[:dashboard_chart] = params[:chart] if CHART_STYLES.key?(params[:chart])
    @chart = CHART_STYLES.key?(session[:dashboard_chart]) ? session[:dashboard_chart] : "bars"

    # "★ Favorites": count only the picked person's starred chores. Off until
    # clicked; once on, it stays on (through Bars/Pie and time range changes)
    # until clicked again.
    @fav_only = favorites_only?(:dashboard)
    history = @fav_only ? ChoreCompletion.where(chore_id: favorite_ids.to_a) : ChoreCompletion.all

    # Time range: everything below counts only chores done in it.
    @from, @to = time_range
    history = history.where(completed_at: @from.beginning_of_day..@to.end_of_day) if @from

    @total = history.count

    # Most-done chores
    chore_counts = history.group(:chore_id).count
    chores = Chore.where(id: chore_counts.keys).index_by(&:id)
    ranked = chore_counts.map { |id, count| [chores[id], count] }
                         .sort_by { |chore, count| [-count, chore.display_order.to_i, chore.id] }
    # One small graph per schedule (daily / weekly / monthly), since daily
    # chores would otherwise crowd out everything else.
    @by_chore = Chore::FREQUENCIES.keys.filter_map do |frequency|
      rows = ranked.select { |chore, _| chore.frequency == frequency }
      next if rows.empty?
      { frequency: frequency, rows: rows.first(TOP_PER_SCHEDULE), more: [rows.size - TOP_PER_SCHEDULE, 0].max,
        other_total: rows.drop(TOP_PER_SCHEDULE).sum(&:last) } # for the pie's "Other" slice
    end

    # Who does the most (archived people included: their history is kept)
    person_counts = history.group(:user_id).count
    people = User.where(id: person_counts.keys).index_by(&:id)
    @by_person = person_counts.map { |id, count| [people[id], count] }
                              .sort_by { |user, count| [-count, user.position.to_i] }
    # Points earned (saved on each completion), same filters as above
    points = history.group(:user_id).sum(:points)
    point_people = User.where(id: points.keys).index_by(&:id)
    @points_by_person = points.filter_map { |id, total| [point_people[id], total] if point_people[id] }
                              .sort_by { |user, total| [-total, user.position.to_i] }
    @total_points = points.values.sum

    @top_chore_for = history.group(:user_id, :chore_id).count
                            .group_by { |(user_id, _), _| user_id }
                            .transform_values { |rows| chores[rows.max_by(&:last).first.last] }

    build_time_buckets(history)
    @people = people
  end

  private

  # Leaderboard: everyone ranked by points this week / month / year (remembered
  # on this device). Counts every chore: the time range and ★ Favorites filters
  # don't apply here.
  def build_leaderboard
    periods = FamilySetting::GOAL_PERIODS
    session[:leaderboard] = params[:board] if periods.key?(params[:board])
    @board_period = periods.key?(session[:leaderboard]) ? session[:leaderboard] : "week"
    earned = FamilySetting.points_in(@board_period)
    settings = points_settings
    rows = User.active.sort_by(&:position).map do |user|
      { user: user, points: earned[user.id].to_i, goal: user.goal_for(@board_period, settings) }
    end.sort_by.with_index { |row, i| [-row[:points], i] }
    # Ties share a place (two people on 30 are both 1st)
    rows.each_with_index do |row, i|
      row[:rank] = i.positive? && rows[i - 1][:points] == row[:points] ? rows[i - 1][:rank] : i + 1
    end
    @leaderboard = rows
  end

  # The chosen time range as [first day, last day], or [nil, nil] for all time.
  def time_range
    if TIME_RANGES.key?(params[:range])
      session[:dashboard_range] = params[:range]
      session[:dashboard_from] = params[:from] if params[:range] == "custom"
      session[:dashboard_to] = params[:to] if params[:range] == "custom"
    end
    @range = TIME_RANGES.key?(session[:dashboard_range]) ? session[:dashboard_range] : "all"

    today = Date.current
    case @range
    when "today"     then [today, today]
    when "week"      then [today.beginning_of_week, today]
    when "month"     then [today.beginning_of_month, today]
    when "year"      then [today.beginning_of_year, today]
    when "past_year" # all of last year, January to December
      last_year = today.prev_year
      [last_year.beginning_of_year, last_year.end_of_year]
    when "custom"
      from = Date.parse(session[:dashboard_from].to_s) rescue nil
      to   = Date.parse(session[:dashboard_to].to_s) rescue nil
      from ||= to
      to ||= from
      return [nil, nil] unless from # no dates picked yet: show everything
      from, to = to, from if from > to
      [from, to]
    else [nil, nil]
    end
  end

  # The "over time" graph: one column per day for ranges up to a month,
  # per month up to two years, otherwise per year.
  def build_time_buckets(history)
    rows = history.pluck(:completed_at, :user_id)
    dates = rows.map { |time, _| time.in_time_zone.to_date }
    first = @from || dates.min || Date.current
    last  = @to   || [dates.max, Date.current].compact.max

    days = (last - first).to_i + 1
    @bucket_unit =
      if days <= 31 then "day"
      elsif (last.year * 12 + last.month) - (first.year * 12 + first.month) < 24 then "month"
      else "year"
      end

    start_of = { "day" => ->(d) { d }, "month" => :beginning_of_month.to_proc, "year" => :beginning_of_year.to_proc }[@bucket_unit]
    step     = { "day" => ->(d) { d + 1 }, "month" => ->(d) { d.next_month }, "year" => ->(d) { d.next_year } }[@bucket_unit]

    grouped = rows.group_by { |time, _| start_of.call(time.in_time_zone.to_date) }
    @buckets = []
    bucket = start_of.call(first)
    while bucket <= last
      bucket_rows = grouped[bucket] || []
      @buckets << { start: bucket, total: bucket_rows.size, by_person: bucket_rows.map(&:last).tally }
      bucket = step.call(bucket)
    end
  end
end
