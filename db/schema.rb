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

ActiveRecord::Schema[8.1].define(version: 2026_01_25_182940) do
  create_table "game_action_logs", force: :cascade do |t|
    t.string "action", null: false
    t.datetime "created_at", null: false
    t.integer "game_id", null: false
    t.datetime "updated_at", null: false
    t.integer "x"
    t.integer "y"
    t.index ["game_id", "created_at"], name: "index_game_action_logs_on_game_id_and_created_at"
    t.index ["game_id"], name: "index_game_action_logs_on_game_id"
  end

  create_table "game_states", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.json "flagged_cells", default: [], null: false
    t.integer "game_id", null: false
    t.json "mines", default: [], null: false
    t.json "opened_cells", default: [], null: false
    t.json "triggered_mine"
    t.datetime "updated_at", null: false
    t.index ["game_id"], name: "index_game_states_on_game_id"
  end

  create_table "games", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "public_id", null: false
    t.string "status", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["public_id"], name: "index_games_on_public_id", unique: true
    t.index ["user_id"], name: "index_games_on_user_id"
  end

  create_table "user_tokens", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "token_digest", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["token_digest"], name: "index_user_tokens_on_token_digest", unique: true
    t.index ["user_id"], name: "index_user_tokens_on_user_id", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_users_on_slug", unique: true
  end

  add_foreign_key "game_action_logs", "games"
  add_foreign_key "game_states", "games"
  add_foreign_key "games", "users"
  add_foreign_key "user_tokens", "users"
end
