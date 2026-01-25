# ABOUTME: Creates token digest storage for API authentication.
# ABOUTME: Persists only hashed tokens for security.
class CreateUserTokens < ActiveRecord::Migration[8.1]
  def change
    create_table :user_tokens do |t|
      t.references :user, null: false, foreign_key: true
      t.string :token_digest, null: false

      t.timestamps
    end

    add_index :user_tokens, :token_digest, unique: true
    add_index :user_tokens, :user_id, unique: true
  end
end
