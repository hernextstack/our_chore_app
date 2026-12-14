# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.1].define(version: 2026_12_14_090000) do
  create_table "chore_completions", force: :cascade do |t|
    t.integer "chore_id", null: false
    t.integer "user_id", null: false
    t.datetime "completed_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "points", default: 0, null: false
    t.index ["chore_id", "completed_at"], name: "index_chore_completions_on_chore_id_and_completed_at"
    t.index ["chore_id"], name: "index_chore_completions_on_chore_id"
    t.index ["user_id", "completed_at"], name: "index_chore_completions_on_user_id_and_completed_at"
    t.index ["user_id"], name: "index_chore_completions_on_user_id"
  end

  create_table "chores", force: :cascade do |t|
    t.string "name"
    t.string "frequency"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "display_order"
    t.string "role", default: "child", null: false
    t.integer "current_completion_id"
    t.integer "weekday"
    t.string "category"
    t.string "source", default: "personal", null: false
    t.integer "default_points"
    t.integer "points"
    t.index ["current_completion_id"], name: "index_chores_on_current_completion_id"
  end

  create_table "family_settings", force: :cascade do |t|
    t.string "points_mode", default: "chore", null: false
    t.integer "daily_points", default: 5, null: false
    t.integer "weekly_points", default: 15, null: false
    t.integer "monthly_points", default: 30, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "weekly_goal", default: 20
    t.integer "monthly_goal", default: 80
    t.integer "yearly_goal", default: 1000
  end

  create_table "favorites", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "chore_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["chore_id"], name: "index_favorites_on_chore_id"
    t.index ["user_id", "chore_id"], name: "index_favorites_on_user_id_and_chore_id", unique: true
    t.index ["user_id"], name: "index_favorites_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "role", default: "child", null: false
    t.integer "position"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "color", default: "coral", null: false
    t.datetime "archived_at"
    t.string "avatar"
    t.boolean "pin_locked", default: false, null: false
    t.string "pin_digest"
    t.integer "weekly_goal"
    t.integer "monthly_goal"
    t.integer "yearly_goal"
    t.index "lower(name)", name: "index_users_on_lower_name", unique: true
    t.index ["archived_at"], name: "index_users_on_archived_at"
  end

  add_foreign_key "chore_completions", "chores", on_delete: :cascade
  add_foreign_key "chore_completions", "users", on_delete: :cascade
  add_foreign_key "chores", "chore_completions", column: "current_completion_id", on_delete: :nullify
  add_foreign_key "favorites", "chores", on_delete: :cascade
  add_foreign_key "favorites", "users", on_delete: :cascade
end
