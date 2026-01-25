# ABOUTME: Records gameplay actions for public viewing logs.
# ABOUTME: Captures action name and optional coordinates.
class CreateGameActionLogs < ActiveRecord::Migration[8.1]
  def change
    create_table :game_action_logs do |t|
      t.references :game, null: false, foreign_key: true
      t.string :action, null: false
      t.integer :x
      t.integer :y

      t.timestamps
    end

    add_index :game_action_logs, %i[game_id created_at]
  end
end
