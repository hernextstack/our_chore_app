# Lets each person choose their own color, instead of it being assigned by
# their order in the list. Existing people keep the color they already had.
class AddColorToUsers < ActiveRecord::Migration[7.1]
  class MigrationUser < ActiveRecord::Base
    self.table_name = "users"
  end

  OLD_ORDER = %w[coral sage lavender rose teal].freeze

  def up
    add_column :users, :color, :string, null: false, default: "coral"
    add_index :users, "lower(name)", unique: true, name: "index_users_on_lower_name"

    MigrationUser.reset_column_information
    MigrationUser.order(:position, :id).each_with_index do |user, index|
      user.update_columns(color: OLD_ORDER[index % OLD_ORDER.size])
    end
  end

  def down
    remove_index :users, name: "index_users_on_lower_name"
    remove_column :users, :color
  end
end
