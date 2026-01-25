# ABOUTME: Tracks a Minesweeper game and orchestrates gameplay actions.
# ABOUTME: Encapsulates status transitions and broadcasts public state.
require "set"
class Game < ApplicationRecord
  class InvalidMove < StandardError; end

  BOARD_SIZE = 9
  MINES_COUNT = 10
  LOG_DISPLAY_LIMIT = 10
  STATUSES = %w[waiting playing won lost ended].freeze

  belongs_to :user
  has_one :game_state, dependent: :destroy
  has_many :game_action_logs, dependent: :destroy

  validates :public_id, presence: true, uniqueness: true
  validates :status, presence: true, inclusion: { in: STATUSES }

  before_validation :ensure_public_id, on: :create
  before_validation :ensure_status, on: :create

  def open_cell!(x, y)
    with_locked_state do
      ensure_playing!
      coord = normalize_coord(x, y)
      validate_coord!(coord)

      opened = game_state.opened_set
      flagged = game_state.flagged_set
      mines = game_state.mine_set

      raise InvalidMove, "flagged cell" if flagged.include?(coord)
      return { changed_cells: [] } if opened.include?(coord)

      if mines.include?(coord)
        opened.add(coord)
        game_state.opened_cells = opened.to_a
        game_state.triggered_mine = coord
        self.status = "lost"
        save!
        game_state.save!
        log_action!("open", coord)
        return { changed_cells: game_state.all_coords }
      end

      newly_opened = game_state.expand_open(coord, mines, opened, flagged)
      opened.merge(newly_opened)
      game_state.opened_cells = opened.to_a
      game_state.save!
      check_for_win!(opened, mines, flagged)
      touch
      log_action!("open", coord)
      { changed_cells: newly_opened.to_a }
    end
  end

  def toggle_flag!(x, y)
    with_locked_state do
      ensure_playing!
      coord = normalize_coord(x, y)
      validate_coord!(coord)

      opened = game_state.opened_set
      raise InvalidMove, "opened cell" if opened.include?(coord)

      flagged = game_state.flagged_set
      if flagged.include?(coord)
        flagged.delete(coord)
      else
        raise InvalidMove, "flag limit" if flagged.size >= MINES_COUNT

        flagged.add(coord)
      end

      game_state.flagged_cells = flagged.to_a
      game_state.save!
      check_for_win!(opened, game_state.mine_set, flagged)
      touch
      log_action!("flag", coord)
      { changed_cells: [ coord ] }
    end
  end

  def chord!(x, y)
    with_locked_state do
      ensure_playing!
      coord = normalize_coord(x, y)
      validate_coord!(coord)

      opened = game_state.opened_set
      raise InvalidMove, "not opened" unless opened.include?(coord)

      mines = game_state.mine_set
      flagged = game_state.flagged_set
      count = game_state.adjacent_mine_count(coord, mines)
      adjacent = game_state.adjacent_coords(coord)
      flag_count = adjacent.count { |neighbor| flagged.include?(neighbor) }
      raise InvalidMove, "flag mismatch" unless flag_count == count

      newly_opened = Set.new
      adjacent.each do |neighbor|
        next if opened.include?(neighbor) || flagged.include?(neighbor)

        if mines.include?(neighbor)
          opened.add(neighbor)
          game_state.opened_cells = opened.to_a
          game_state.triggered_mine = neighbor
          self.status = "lost"
          save!
          game_state.save!
          log_action!("chord", coord)
          return { changed_cells: game_state.all_coords }
        end

        expanded = game_state.expand_open(neighbor, mines, opened, flagged)
        newly_opened.merge(expanded)
        opened.merge(expanded)
      end

      if newly_opened.empty?
        raise InvalidMove, "no cells to open"
      end

      game_state.opened_cells = opened.to_a
      game_state.save!
      check_for_win!(opened, mines, flagged)
      touch
      log_action!("chord", coord)
      { changed_cells: newly_opened.to_a }
    end
  end

  def end_game!
    with_locked_state do
      raise InvalidMove, "already ended" if status == "ended"

      self.status = "ended"
      save!
      log_action!("end", nil)
      { changed_cells: game_state.all_coords }
    end
  end

  def public_state
    {
      status: status,
      updated_at: updated_at.iso8601,
      board: game_state.render_board(status: status)
    }
  end

  def logs_for_display
    game_action_logs.order(created_at: :desc).limit(LOG_DISPLAY_LIMIT)
  end

  private

  def ensure_public_id
    return if public_id.present?

    loop do
      candidate = SecureRandom.hex(12)
      next if self.class.exists?(public_id: candidate)

      self.public_id = candidate
      break
    end
  end

  def ensure_status
    self.status ||= "playing"
  end

  def ensure_playing!
    raise InvalidMove, "invalid status" unless status == "playing"
  end

  def with_locked_state
    game_state.with_lock do
      GameState.transaction do
        yield
      end
    end
  end

  def log_action!(action, coord)
    game_action_logs.create!(
      action: action,
      x: coord&.first,
      y: coord&.last
    )
  end

  def normalize_coord(x, y)
    [ x.to_i, y.to_i ]
  end

  def validate_coord!(coord)
    x, y = coord
    unless x.between?(0, BOARD_SIZE - 1) && y.between?(0, BOARD_SIZE - 1)
      raise InvalidMove, "out of bounds"
    end
  end

  def check_for_win!(opened, mines, flagged)
    return if status != "playing"

    total_safe = BOARD_SIZE * BOARD_SIZE - mines.size
    if opened.size >= total_safe
      self.status = "won"
      save!
      return
    end

    if flagged.size == mines.size && mines.subset?(flagged)
      self.status = "won"
      save!
    end
  end
end
