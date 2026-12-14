class AddBackgroundToChores < ActiveRecord::Migration[6.1]
  def change
    add_column :chores, :background, :string
  end
end
