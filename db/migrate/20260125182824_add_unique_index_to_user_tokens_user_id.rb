# ABOUTME: Ensures each user has only one token record.
# ABOUTME: Adds a unique index to reinforce model validation.
class AddUniqueIndexToUserTokensUserId < ActiveRecord::Migration[8.1]
  def change
    add_index :user_tokens, :user_id, unique: true, if_not_exists: true
  end
end
