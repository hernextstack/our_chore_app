class AddDisplayOrderToChores < ActiveRecord::Migration[6.1]
  def change
    add_column :chores, :display_order, :integer
  end
end
