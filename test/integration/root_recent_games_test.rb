# ABOUTME: Verifies the root page lists recent games.
# ABOUTME: Ensures only the latest 10 games are shown.
require "test_helper"

class RootRecentGamesTest < ActionDispatch::IntegrationTest
  test "root shows the 10 most recent games" do
    user = User.create!(name: "Player")
    games = []
    12.times do |idx|
      games << Game.create!(
        user: user,
        status: "playing",
        public_id: "public-#{idx.to_s.rjust(2, "0")}",
        created_at: idx.minutes.ago,
        updated_at: idx.minutes.ago
      )
      GameState.create!(game: games.last, mines: [ [ 0, 0 ] ])
    end

    get root_path

    assert_response :success
    games.last(2).each do |game|
      assert_not_includes response.body, "Game #{game.public_id.first(8)}"
    end

    games.first(10).each do |game|
      assert_includes response.body, "Game #{game.public_id.first(8)}"
    end
  end
end
