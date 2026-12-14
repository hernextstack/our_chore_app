# Where a chore came from:
#   "library"  - added from the chore library (config/chore_catalog.yml), unchanged
#   "personal" - typed in by the family, or a library chore they edited
class AddSourceToChores < ActiveRecord::Migration[7.1]
  class MigrationChore < ActiveRecord::Base
    self.table_name = "chores"
  end

  def up
    add_column :chores, :source, :string, null: false, default: "personal"

    # Existing chores that match a library chore (same name, list and
    # schedule) are library chores.
    library = YAML.safe_load_file(Rails.root.join("config/chore_catalog.yml")).flat_map do |frequency, categories|
      categories.values.flatten.flat_map do |chore|
        roles = { "parent" => %w[parent], "child" => %w[child], "both" => %w[parent child] }.fetch(chore["for"].to_s, [])
        roles.map { |role| [chore["name"].to_s.downcase, role, frequency] }
      end
    end.to_set

    MigrationChore.reset_column_information
    MigrationChore.find_each do |chore|
      if library.include?([chore.name.to_s.squish.downcase, chore.role, chore.frequency])
        chore.update_columns(source: "library")
      end
    end
  end

  def down
    remove_column :chores, :source
  end
end
