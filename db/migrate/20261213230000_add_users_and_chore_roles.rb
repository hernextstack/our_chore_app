# Moves from "one list per person" to a Parent list and a Kid list.
#
# - Creates a `users` table (name + role: "parent" or "child").
# - Gives each chore a `role` saying which list it belongs to.
# - Records who completed a chore (`completed_by`) and when (`completed_at`),
#   replacing the old `background` color column.
# - Merges kid chores that existed once per kid (e.g. "Pickup room") into one
#   shared Kid-list chore.
class AddUsersAndChoreRoles < ActiveRecord::Migration[7.1]
  # Lightweight stand-ins so this migration keeps working even if the real
  # models change later.
  class MigrationUser < ActiveRecord::Base
    self.table_name = "users"
  end

  class MigrationChore < ActiveRecord::Base
    self.table_name = "chores"
  end

  PARENT_NAMES = %w[Mom Dad Mum Mama Papa Parent].freeze
  OLD_DONE = "bg-emerald-500".freeze

  def up
    create_table :users do |t|
      t.string :name, null: false
      t.string :role, null: false, default: "child"
      t.integer :position
      t.timestamps
    end

    add_column :chores, :role, :string, null: false, default: "child"
    add_reference :chores, :completed_by, foreign_key: { to_table: :users }
    add_column :chores, :completed_at, :datetime

    MigrationUser.reset_column_information
    MigrationChore.reset_column_information

    # 1. One user per person who had chores, in the order they appeared.
    names = MigrationChore.order(:display_order, :id).pluck(:person).compact.uniq
    users = names.each_with_index.to_h do |name, index|
      role = PARENT_NAMES.include?(name) ? "parent" : "child"
      [name, MigrationUser.create!(name: name, role: role, position: index)]
    end

    # 2. Each chore moves to its person's list and keeps its done state.
    MigrationChore.find_each do |chore|
      user = users[chore.person]
      done = chore.background == OLD_DONE && user
      chore.update_columns(
        role: user&.role || "child",
        completed_by_id: done ? user.id : nil,
        completed_at: done ? chore.updated_at : nil
      )
    end

    # 3. Kid chores with the same name and frequency become one shared chore.
    kid_chores = MigrationChore.where(role: "child").order(:display_order, :id)
    kid_chores.group_by { |c| [c.frequency, c.name.to_s.strip.downcase] }.each_value do |copies|
      keep, *extras = copies
      next if extras.empty?

      finished = copies.find(&:completed_by_id)
      keep.update_columns(completed_by_id: finished&.completed_by_id, completed_at: finished&.completed_at)
      MigrationChore.where(id: extras.map(&:id)).delete_all
    end

    remove_column :chores, :person
    remove_column :chores, :background
  end

  def down
    raise ActiveRecord::IrreversibleMigration,
          "Restore from the backup taken before this migration instead."
  end
end
