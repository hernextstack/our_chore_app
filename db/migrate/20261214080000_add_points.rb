# Points for chores.
#   chores.default_points - the chore's own value (from the chore library)
#   chores.points         - a value the family chose; overrides any default
#   chore_completions.points - points earned, saved when the chore was done,
#                              so changing a chore's points later doesn't
#                              rewrite the past
#   family_settings       - how defaults work: each chore's own points, or
#                           one value per schedule (daily / weekly / monthly)
class AddPoints < ActiveRecord::Migration[7.1]
  class MigrationChore < ActiveRecord::Base
    self.table_name = "chores"
  end

  def up
    create_table :family_settings do |t|
      t.string :points_mode, null: false, default: "chore"
      t.integer :daily_points, null: false, default: 5
      t.integer :weekly_points, null: false, default: 15
      t.integer :monthly_points, null: false, default: 30
      t.timestamps
    end

    add_column :chores, :default_points, :integer
    add_column :chores, :points, :integer
    add_column :chore_completions, :points, :integer, null: false, default: 0

    # Existing chores get their library value when the name, list and
    # schedule match a library chore.
    catalog = {}
    YAML.safe_load_file(Rails.root.join("config/chore_catalog.yml")).each do |frequency, categories|
      categories.each_value do |chores|
        Array(chores).each do |chore|
          roles = { "parent" => %w[parent], "child" => %w[child], "both" => %w[parent child] }.fetch(chore["for"].to_s, [])
          roles.each { |role| catalog[[chore["name"].to_s.downcase, role, frequency]] = chore["points"] }
        end
      end
    end
    schedule_defaults = { "daily" => 5, "weekly" => 15, "monthly" => 30 }

    MigrationChore.reset_column_information
    MigrationChore.find_each do |chore|
      value = catalog[[chore.name.to_s.squish.downcase, chore.role, chore.frequency]]
      chore.update_columns(default_points: value)
      # Past completions earn what the chore is worth today.
      earned = value || schedule_defaults[chore.frequency]
      execute("UPDATE chore_completions SET points = #{earned.to_i} WHERE chore_id = #{chore.id.to_i}")
    end
  end

  def down
    remove_column :chore_completions, :points
    remove_column :chores, :points
    remove_column :chores, :default_points
    drop_table :family_settings
  end
end
