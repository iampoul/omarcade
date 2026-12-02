import QtQuick
import "Model.js" as Model

Canvas {
  id: canvas

  property var game: null
  property color accent
  property color foreground

  function rgba(color, alpha) {
    return Qt.rgba(color.r, color.g, color.b, alpha)
  }

  onWidthChanged: requestPaint()
  onHeightChanged: requestPaint()
  onAccentChanged: requestPaint()
  onForegroundChanged: requestPaint()

  onPaint: {
    var ctx = getContext("2d")
    ctx.reset()
    ctx.clearRect(0, 0, width, height)
    if (!game || width <= 0 || height <= 0) return

    var boardSize = Math.min(width, height) - 8
    var offsetX = (width - boardSize) / 2
    var offsetY = (height - boardSize) / 2
    var cell = boardSize / Model.GRID
    var inset = Math.max(1, cell * 0.09)

    ctx.fillStyle = rgba(foreground, 0.025)
    ctx.fillRect(offsetX, offsetY, boardSize, boardSize)
    ctx.strokeStyle = rgba(foreground, 0.13)
    ctx.lineWidth = 1
    ctx.strokeRect(offsetX + 0.5, offsetY + 0.5, boardSize - 1, boardSize - 1)

    for (var i = game.snake.length - 1; i >= 0; i--) {
      var segment = game.snake[i]
      ctx.fillStyle = i === 0 ? accent : rgba(foreground, 0.62)
      ctx.fillRect(
        offsetX + segment.x * cell + inset,
        offsetY + segment.y * cell + inset,
        Math.max(1, cell - inset * 2),
        Math.max(1, cell - inset * 2)
      )
    }

    if (game.food) {
      var centerX = offsetX + (game.food.x + 0.5) * cell
      var centerY = offsetY + (game.food.y + 0.5) * cell
      ctx.beginPath()
      ctx.arc(centerX, centerY, Math.max(2, cell * 0.27), 0, Math.PI * 2)
      ctx.fillStyle = accent
      ctx.fill()
    }
  }
}
