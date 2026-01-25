# ABOUTME: Exercises core game state transitions on actions.
# ABOUTME: Validates loss behavior when opening a mine.
require "test_helper"

class GameTest < ActiveSupport::TestCase
  test "opening a mine loses the game and marks the trigger" do
    user = User.create!(name: "Player")
    game = Game.create!(user: user, status: "playing", public_id: "public-2")
    GameState.create!(
      game: game,
      mines: [ [ 0, 0 ] ],
      opened_cells: [],
      flagged_cells: []
    )

    game.open_cell!(0, 0)

    assert_equal "lost", game.status
    assert_equal [ 0, 0 ], game.game_state.triggered_mine
  end

  test "flagging more than the limit raises an error" do
    user = User.create!(name: "Player")
    game = Game.create!(user: user, status: "playing", public_id: "public-3")
    GameState.create!(
      game: game,
      mines: [ [ 0, 0 ] ],
      opened_cells: [],
      flagged_cells: (0..8).map { |i| [ i, 0 ] } + [ [ 0, 1 ] ]
    )

    assert_raises(Game::InvalidMove) do
      game.toggle_flag!(1, 1)
    end
  end
end
