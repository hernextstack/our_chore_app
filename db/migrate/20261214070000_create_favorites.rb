# A person's starred chores. One row per person per starred chore; deleted
# along with the person or the chore.
class CreateFavorites < ActiveRecord::Migration[7.1]
  def change
    create_table :favorites do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.references :chore, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps
    end
    add_index :favorites, [:user_id, :chore_id], unique: true
  end
end
