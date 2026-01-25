# ABOUTME: Serves spectator views and handles authenticated game actions.
# ABOUTME: Returns public game state for MCP-based clients.
class GamesController < ApplicationController
  before_action :set_game
  before_action :authenticate_user!, only: %i[open flag chord end]
  before_action :authorize_game_owner!, only: %i[open flag chord end]
  skip_before_action :verify_authenticity_token, only: %i[open flag chord end]

  def show
  end

  def state
    render json: { game: @game.public_state }
  end

  def open
    result = @game.open_cell!(params[:x], params[:y])
    broadcast_updates(result[:changed_cells])
    render json: { game: @game.public_state }
  rescue Game::InvalidMove
    render json: { error: "invalid_move" }, status: :unprocessable_entity
  end

  def flag
    result = @game.toggle_flag!(params[:x], params[:y])
    broadcast_updates(result[:changed_cells])
    render json: { game: @game.public_state }
  rescue Game::InvalidMove
    render json: { error: "invalid_move" }, status: :unprocessable_entity
  end

  def chord
    result = @game.chord!(params[:x], params[:y])
    broadcast_updates(result[:changed_cells])
    render json: { game: @game.public_state }
  rescue Game::InvalidMove
    render json: { error: "invalid_move" }, status: :unprocessable_entity
  end

  def end
    result = @game.end_game!
    broadcast_updates(result[:changed_cells])
    render json: { game: @game.public_state }
  rescue Game::InvalidMove
    render json: { error: "invalid_move" }, status: :unprocessable_entity
  end

  private

  def set_game
    @game = Game.includes(:game_state, :user).find_by!(public_id: params[:public_id])
  end

  def authorize_game_owner!
    return if @game.user == current_user

    render json: { error: "unauthorized" }, status: :unauthorized
    return
  end

  def broadcast_updates(changed_cells)
    GameBroadcaster.broadcast(@game, changed_cells: changed_cells)
  end
end
