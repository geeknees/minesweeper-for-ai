# ABOUTME: Stores confidential minefield state for each game.
# ABOUTME: Persists mines, opened cells, and flag positions.
class CreateGameStates < ActiveRecord::Migration[8.1]
  def change
    create_table :game_states do |t|
      t.references :game, null: false, foreign_key: true
      t.json :mines, null: false, default: []
      t.json :opened_cells, null: false, default: []
      t.json :flagged_cells, null: false, default: []
      t.json :triggered_mine

      t.timestamps
    end
  end
end
