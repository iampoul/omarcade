import QtQuick
import "Model.js" as Model

// Draws the ring, its target band, and the current pulse radius.
Canvas {
  id: canvas

  property var game: null
  property color accent
  property color foreground

  readonly property real tau: Math.PI * 2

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

    var radius = Math.min(width, height) / 2 - 10
    var cx = width / 2
    var cy = height / 2

    // Target band: the hit zone is a wide faint ring, perfection is narrower.
    ctx.lineWidth = Math.max(2, Model.HIT_WINDOW * 2 * radius)
    ctx.strokeStyle = rgba(foreground, 0.07)
    ctx.beginPath()
    ctx.arc(cx, cy, game.target * radius, 0, canvas.tau)
    ctx.stroke()

    ctx.lineWidth = Math.max(1, Model.PERFECT_WINDOW * 2 * radius)
    ctx.strokeStyle = rgba(foreground, 0.2)
    ctx.beginPath()
    ctx.arc(cx, cy, game.target * radius, 0, canvas.tau)
    ctx.stroke()

    // The pulse itself.
    ctx.lineWidth = Math.max(1.5, radius * 0.012)
    ctx.strokeStyle = rgba(accent, 0.9)
    ctx.beginPath()
    ctx.arc(cx, cy, Math.max(0.5, game.radius * radius), 0, canvas.tau)
    ctx.stroke()

    ctx.beginPath()
    ctx.arc(cx, cy, Math.max(1, radius * 0.012), 0, canvas.tau)
    ctx.fillStyle = rgba(foreground, 0.45)
    ctx.fill()
  }
}
