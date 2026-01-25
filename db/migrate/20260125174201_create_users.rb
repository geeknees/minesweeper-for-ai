# ABOUTME: Defines the users table for public identities.
# ABOUTME: Stores display name and slug for URLs.
class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :name, null: false
      t.string :slug, null: false

      t.timestamps
    end

    add_index :users, :slug, unique: true
  end
end
