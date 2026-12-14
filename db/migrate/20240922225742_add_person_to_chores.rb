class AddPersonToChores < ActiveRecord::Migration[6.1]
  def change
    add_column :chores, :person, :string
  end
end
