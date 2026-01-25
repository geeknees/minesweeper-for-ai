# ABOUTME: Exercises the JSON API flow for starting and playing games.
# ABOUTME: Confirms auth requirements and public state access.
require "test_helper"

class GameApiTest < ActionDispatch::IntegrationTest
  def auth_headers(token)
    { "Authorization" => "Bearer #{token}" }
  end

  test "start creates a new game" do
    user = User.create!(name: "Player")
    token = UserToken.issue_for(user)

    post "/users/#{user.slug}/start", headers: auth_headers(token)

    assert_response :success
    body = response.parsed_body
    assert body["public_id"].present?
    assert_equal "/games/#{body["public_id"]}", body["game_url"]
  end

  test "state is public and returns a board" do
    user = User.create!(name: "Player")
    token = UserToken.issue_for(user)

    post "/users/#{user.slug}/start", headers: auth_headers(token)
    public_id = response.parsed_body.fetch("public_id")

    get "/games/#{public_id}/state"

    assert_response :success
    board = response.parsed_body.dig("game", "board")
    assert_equal 9, board.size
    assert_equal 9, board.first.size
  end

  test "open requires authentication" do
    user = User.create!(name: "Player")
    token = UserToken.issue_for(user)

    post "/users/#{user.slug}/start", headers: auth_headers(token)
    public_id = response.parsed_body.fetch("public_id")

    post "/games/#{public_id}/open", params: { x: 0, y: 0 }

    assert_response :unauthorized
  end

  test "end reveals mines" do
    user = User.create!(name: "Player")
    token = UserToken.issue_for(user)

    post "/users/#{user.slug}/start", headers: auth_headers(token)
    public_id = response.parsed_body.fetch("public_id")

    post "/games/#{public_id}/end", headers: auth_headers(token)

    assert_response :success
    board = response.parsed_body.dig("game", "board")
    assert_includes board.flatten, "M"
    assert_equal "ended", response.parsed_body.dig("game", "status")
  end
end
