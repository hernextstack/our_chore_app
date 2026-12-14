# Archiving hides a person from the chore board and "Who's here?" while
# keeping them (and their chore history) in the database. Restoring clears it.
class AddArchivedAtToUsers < ActiveRecord::Migration[7.1]
  def change
    add_column :users, :archived_at, :datetime
    add_index :users, :archived_at
  end
end
