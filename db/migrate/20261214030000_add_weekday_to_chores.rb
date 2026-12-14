# Lets a weekly chore be due on a particular day of the week.
# 0 = Sunday ... 6 = Saturday (Ruby's Date#wday). Empty means "any day".
class AddWeekdayToChores < ActiveRecord::Migration[7.1]
  def change
    add_column :chores, :weekday, :integer
  end
end
