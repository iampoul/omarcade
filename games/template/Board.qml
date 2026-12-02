import QtQuick

Canvas {
  property var game: null
  property color accent
  property color foreground

  onPaint: {
    var ctx = getContext("2d")
    ctx.reset()
    ctx.clearRect(0, 0, width, height)
    if (!game) return
    var side = Math.min(width, height) * (0.15 + Math.min(game.score, 10) * 0.025)
    ctx.fillStyle = accent
    ctx.fillRect((width - side) / 2, (height - side) / 2, side, side)
  }
}
