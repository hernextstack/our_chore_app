# The category a chore belongs to, e.g. "Kitchen" or "Life skills".
# Optional: chores typed in by hand have none.
class AddCategoryToChores < ActiveRecord::Migration[7.1]
  def change
    add_column :chores, :category, :string
  end
end
