# ABOUTME: Manages user creation, token issuance, and public game lists.
# ABOUTME: Provides a start endpoint for authenticated game creation.
class UsersController < ApplicationController
  skip_before_action :verify_authenticity_token, only: :start
  before_action :authenticate_user!, only: :start

  def new
    @display_name = User.generate_display_name
    @form_rendered_at = Time.current.to_i
  end

  def create
    @display_name = params[:name].presence || User.generate_display_name
    @form_rendered_at = Time.current.to_i

    if bot_check_failed?
      flash.now[:alert] = "Bot checks failed. Please try again."
      render :new, status: :unprocessable_entity
      return
    end

    @user = User.new(name: @display_name)
    if @user.save
      @token = UserToken.issue_for(@user)
      @base_url = request.base_url
      render :created
    else
      flash.now[:alert] = @user.errors.full_messages.to_sentence
      render :new, status: :unprocessable_entity
    end
  end

  def games
    @user = User.find_by!(slug: params[:slug])
    @games = @user.games.order(created_at: :desc)

    respond_to do |format|
      format.html
      format.json do
        render json: {
          games: @games.map { |game| public_game_payload(game) }
        }
      end
    end
  end

  def start
    user = User.find_by!(slug: params[:slug])
    if current_user != user
      render json: { error: "unauthorized" }, status: :unauthorized
      return
    end

    game = user.games.build(status: "playing")
    mines = GameState.generate_mines

    Game.transaction do
      game.save!
      game.create_game_state!(mines: mines, opened_cells: [], flagged_cells: [])
      game.game_action_logs.create!(action: "start")
    end

    render json: {
      public_id: game.public_id,
      game_url: "/games/#{game.public_id}"
    }
  rescue ActiveRecord::RecordInvalid
    render json: { error: "invalid_request" }, status: :unprocessable_entity
  end

  private

  def bot_check_failed?
    honeypot_filled? || time_trap_failed?
  end

  def honeypot_filled?
    params[:nickname].present?
  end

  def time_trap_failed?
    rendered_at = params[:form_rendered_at].to_i
    return true if rendered_at.zero?

    Time.current.to_i - rendered_at < 3
  end

  def public_game_payload(game)
    {
      public_id: game.public_id,
      status: game.status,
      updated_at: game.updated_at.iso8601
    }
  end
end
