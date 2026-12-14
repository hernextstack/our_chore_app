# A built-in avatar (an emoji like 🦊) each person can pick.
# Empty means "show the first letter of their name", like before.
class AddAvatarToUsers < ActiveRecord::Migration[7.1]
  def change
    add_column :users, :avatar, :string
  end
end
