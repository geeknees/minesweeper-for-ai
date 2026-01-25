# ABOUTME: Records each gameplay action for spectator visibility.
# ABOUTME: Stores action name with optional coordinates.
class GameActionLog < ApplicationRecord
  ACTIONS = %w[start open flag chord end].freeze

  belongs_to :game

  validates :action, presence: true, inclusion: { in: ACTIONS }
end
