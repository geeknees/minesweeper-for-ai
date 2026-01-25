# ABOUTME: Creates games owned by users with public identifiers.
# ABOUTME: Tracks current status for gameplay transitions.
class CreateGames < ActiveRecord::Migration[8.1]
  def change
    create_table :games do |t|
      t.references :user, null: false, foreign_key: true
      t.string :public_id, null: false
      t.string :status, null: false

      t.timestamps
    end

    add_index :games, :public_id, unique: true
  end
end
