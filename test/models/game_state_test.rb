# ABOUTME: Verifies board rendering rules by game status.
# ABOUTME: Ensures mines and flags are exposed correctly on loss/end.
require "test_helper"

class GameStateTest < ActiveSupport::TestCase
  test "renders lost and ended boards with correct mine markers" do
    user = User.create!(name: "Viewer")
    game = Game.create!(user: user, status: "lost", public_id: "public-1")
    state = GameState.create!(
      game: game,
      mines: [ [ 0, 0 ], [ 1, 1 ] ],
      opened_cells: [ [ 0, 1 ] ],
      flagged_cells: [ [ 2, 2 ] ],
      triggered_mine: [ 0, 0 ]
    )

    lost_board = state.render_board(status: "lost")

    assert_equal "X", lost_board[0][0]
    assert_equal "M", lost_board[1][1]
    assert_equal "!", lost_board[2][2]

    ended_board = state.render_board(status: "ended")

    assert_equal "M", ended_board[0][0]
    assert_equal "M", ended_board[1][1]
    assert_equal "!", ended_board[2][2]
    assert_not_includes ended_board.flatten, "X"
  end
end
