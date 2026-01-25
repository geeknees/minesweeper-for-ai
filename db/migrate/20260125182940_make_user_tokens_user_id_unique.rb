# ABOUTME: Enforces unique user token ownership in the database.
# ABOUTME: Rebuilds the index to ensure uniqueness is applied.
class MakeUserTokensUserIdUnique < ActiveRecord::Migration[8.1]
  def change
    remove_index :user_tokens, :user_id
    add_index :user_tokens, :user_id, unique: true
  end
end
