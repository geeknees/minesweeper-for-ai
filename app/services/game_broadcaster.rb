# ABOUTME: Broadcasts Turbo Stream updates for game spectators.
# ABOUTME: Sends per-cell updates along with status and log changes.
class GameBroadcaster
  def self.broadcast(game, changed_cells:)
    return if changed_cells.empty?

    stream = stream_name(game)
    changed_cells.each do |coord|
      x, y = coord
      Turbo::StreamsChannel.broadcast_replace_to(
        stream,
        target: cell_dom_id(x, y),
        partial: "games/cell",
        locals: { game: game, x: x, y: y }
      )
    end

    Turbo::StreamsChannel.broadcast_replace_to(
      stream,
      target: "game-status",
      partial: "games/status",
      locals: { game: game }
    )

    Turbo::StreamsChannel.broadcast_replace_to(
      stream,
      target: "game-logs",
      partial: "games/logs",
      locals: { game: game }
    )
  end

  def self.stream_name(game)
    "game_#{game.public_id}"
  end

  def self.cell_dom_id(x, y)
    "cell-#{x}-#{y}"
  end
end
