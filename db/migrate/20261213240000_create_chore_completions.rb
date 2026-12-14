# Keeps a permanent history of who completed which chore, and when.
#
# - `chore_completions` is the join table between users and chores: one row
#   every time someone checks a chore off. "Start fresh" never deletes these.
# - `chores.current_completion_id` points at the completion that counts right
#   now (the chore shows as done). "Start fresh" just clears this pointer.
# - Replaces the earlier `chores.completed_by_id` / `chores.completed_at`.
class CreateChoreCompletions < ActiveRecord::Migration[7.1]
  class MigrationChore < ActiveRecord::Base
    self.table_name = "chores"
  end

  class MigrationCompletion < ActiveRecord::Base
    self.table_name = "chore_completions"
  end

  def up
    create_table :chore_completions do |t|
      t.references :chore, null: false, foreign_key: { on_delete: :cascade }
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.datetime :completed_at, null: false
      t.timestamps
    end
    add_index :chore_completions, [:chore_id, :completed_at]
    add_index :chore_completions, [:user_id, :completed_at]

    # If a completion is deleted (an "undo"), the chore simply stops being done.
    add_reference :chores, :current_completion,
                  foreign_key: { to_table: :chore_completions, on_delete: :nullify }

    MigrationChore.reset_column_information
    MigrationChore.where.not(completed_by_id: nil).find_each do |chore|
      completion = MigrationCompletion.create!(
        chore_id: chore.id,
        user_id: chore.completed_by_id,
        completed_at: chore.completed_at || chore.updated_at
      )
      chore.update_columns(current_completion_id: completion.id)
    end

    remove_reference :chores, :completed_by, foreign_key: { to_table: :users }
    remove_column :chores, :completed_at
  end

  def down
    raise ActiveRecord::IrreversibleMigration,
          "Restore from the backup taken before this migration instead."
  end
end
