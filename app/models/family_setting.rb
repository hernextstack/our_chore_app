# Family-wide settings (one row). For now: how chores get their default points.
#   points_mode "chore"    - each chore's own points (from the chore library)
#   points_mode "schedule" - every chore is worth the value for its schedule
# A chore's own chosen points always override either default.
class FamilySetting < ApplicationRecord
  POINTS_MODES = {
    "chore"    => "Each chore's own points",
    "schedule" => "By schedule (daily, weekly, monthly)"
  }.freeze

  # Points goals. Each period: its label, and the column holding the goal
  # (on family_settings for the family default, on users for a person's own).
  GOAL_PERIODS = {
    "week"  => { label: "This week",  column: :weekly_goal },
    "month" => { label: "This month", column: :monthly_goal },
    "year"  => { label: "This year",  column: :yearly_goal }
  }.freeze

  validates :points_mode, inclusion: { in: POINTS_MODES.keys }
  validates :weekly_goal, :monthly_goal, :yearly_goal,
            numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 99_999 }, allow_nil: true
  validates :daily_points, :weekly_points, :monthly_points,
            numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 999 }

  def self.current
    first_or_create!
  end

  def by_schedule?
    points_mode == "schedule"
  end

  # The family's default goal for "week" / "month" / "year" (nil = no goal).
  def goal_for(period)
    self[GOAL_PERIODS.fetch(period)[:column]]
  end

  # The time span of "this week" (Monday to Sunday), "this month" or "this year".
  def self.period_range(period, now = Time.current)
    case period
    when "week"  then now.beginning_of_week..now.end_of_week
    when "month" then now.beginning_of_month..now.end_of_month
    else now.beginning_of_year..now.end_of_year
    end
  end

  # Points each person earned in that span: { user_id => points }.
  def self.points_in(period)
    ChoreCompletion.where(completed_at: period_range(period)).group(:user_id).sum(:points)
  end

  def points_for(frequency)
    { "daily" => daily_points, "weekly" => weekly_points, "monthly" => monthly_points }.fetch(frequency, daily_points)
  end
end
