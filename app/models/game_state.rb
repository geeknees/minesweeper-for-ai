# ABOUTME: Stores confidential Minesweeper state for a single game.
# ABOUTME: Computes board views and expansion logic for openings.
require "set"

class GameState < ApplicationRecord
  belongs_to :game

  attribute :mines, default: []
  attribute :opened_cells, default: []
  attribute :flagged_cells, default: []

  validates :mines, presence: true

  def self.generate_mines
    coords = all_coords
    coords.sample(Game::MINES_COUNT)
  end

  def mine_set
    Set.new(normalized_cells(mines))
  end

  def opened_set
    Set.new(normalized_cells(opened_cells))
  end

  def flagged_set
    Set.new(normalized_cells(flagged_cells))
  end

  def render_board(status:)
    mines_set = mine_set
    opened = opened_set
    flagged = flagged_set

    Array.new(Game::BOARD_SIZE) do |y|
      Array.new(Game::BOARD_SIZE) do |x|
        cell_display([ x, y ], status: status, mines: mines_set, opened: opened, flagged: flagged)
      end
    end
  end

  def cell_display(coord, status:, mines:, opened:, flagged:)
    if flagged.include?(coord)
      return "!" if reveal_wrong_flag?(coord, status, mines)

      return "F"
    end

    if reveal_mine?(coord, status, mines)
      return "X" if status == "lost" && normalized_triggered_mine == coord

      return "M"
    end

    if opened.include?(coord)
      return adjacent_mine_count(coord, mines).to_s
    end

    "#"
  end

  def expand_open(start_coord, mines, opened, flagged)
    to_open = Set.new
    queue = [ start_coord ]

    until queue.empty?
      coord = queue.shift
      next if to_open.include?(coord)
      next if opened.include?(coord)
      next if mines.include?(coord) || flagged.include?(coord)

      to_open.add(coord)
      next unless adjacent_mine_count(coord, mines).zero?

      adjacent_coords(coord).each do |neighbor|
        queue << neighbor unless to_open.include?(neighbor)
      end
    end

    to_open
  end

  def adjacent_mine_count(coord, mines)
    adjacent_coords(coord).count { |neighbor| mines.include?(neighbor) }
  end

  def adjacent_coords(coord)
    x, y = coord
    coords = []
    (-1..1).each do |dx|
      (-1..1).each do |dy|
        next if dx.zero? && dy.zero?

        nx = x + dx
        ny = y + dy
        next unless nx.between?(0, Game::BOARD_SIZE - 1) && ny.between?(0, Game::BOARD_SIZE - 1)

        coords << [ nx, ny ]
      end
    end
    coords
  end

  def all_coords
    self.class.all_coords
  end

  def self.all_coords
    (0...Game::BOARD_SIZE).flat_map do |y|
      (0...Game::BOARD_SIZE).map { |x| [ x, y ] }
    end
  end

  private

  def normalized_cells(cells)
    Array(cells).map { |pair| [ pair[0].to_i, pair[1].to_i ] }
  end

  def reveal_mine?(coord, status, mines)
    return false unless mines.include?(coord)

    status == "lost" || status == "ended"
  end

  def reveal_wrong_flag?(coord, status, mines)
    return false unless status == "lost" || status == "ended"

    !mines.include?(coord)
  end

  def normalized_triggered_mine
    return nil if triggered_mine.nil?

    [ triggered_mine[0].to_i, triggered_mine[1].to_i ]
  end
end
