# Points goals for this week, this month and this year.
#   family_settings.*_goal - the family default (empty = no goal)
#   users.*_goal           - a person's own goal; empty uses the default,
#                            0 means "no goal" for that person
class AddGoals < ActiveRecord::Migration[7.1]
  def change
    add_column :family_settings, :weekly_goal, :integer, default: 20
    add_column :family_settings, :monthly_goal, :integer, default: 80
    add_column :family_settings, :yearly_goal, :integer, default: 1000
    add_column :users, :weekly_goal, :integer
    add_column :users, :monthly_goal, :integer
    add_column :users, :yearly_goal, :integer
  end
end
