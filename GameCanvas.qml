import QtQuick
import "Model.js" as Model

Canvas {
  id: canvas

  property var game: null
  property color accent: "#ffd60a"
  property color foreground: "#a6adc8"
  property color surface: "#1a1b26"
  property bool decorativeMotion: true
  property real cameraY: 0
  property var fragments: []
  readonly property bool hasFragments: fragments.length > 0

  function reset() {
    cameraY = 0
    fragments = []
    requestPaint()
  }

  function addFragment(fragment) {
    if (!decorativeMotion || !fragment) return
    var copy = {
      x: fragment.x,
      y: fragment.y,
      width: fragment.width,
      vy: 0,
      drift: fragment.x < 0 ? -24 : 24,
      alpha: 0.75
    }
    fragments = fragments.concat([copy])
  }

  function advance(seconds) {
    var dt = Math.max(0, Math.min(0.05, seconds))
    var viewHeight = height / Math.max(0.001, scaleFactor())
    var target = Math.max(0, game.slabs.length * Model.SLAB_HEIGHT - viewHeight * 0.58)
    cameraY += (target - cameraY) * Math.min(1, dt * 9)

    if (fragments.length > 0) {
      var next = []
      for (var i = 0; i < fragments.length; i++) {
        var fragment = fragments[i]
        fragment.vy += 430 * dt
        fragment.y -= fragment.vy * dt
        fragment.x += fragment.drift * dt
        fragment.alpha -= dt * 0.8
        if (fragment.alpha > 0 && fragment.y > cameraY - viewHeight * 0.4)
          next.push(fragment)
      }
      fragments = next
    }
    requestPaint()
  }

  function scaleFactor() {
    return width / 350
  }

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

    var scale = scaleFactor()
    var slabHeight = Model.SLAB_HEIGHT * scale

    function screenX(worldX) {
      return width / 2 + worldX * scale
    }
    function screenY(worldY) {
      return height - 24 - (worldY - cameraY) * scale - slabHeight
    }
    function slab(x, y, slabWidth, color, alpha) {
      var px = screenX(x)
      var py = screenY(y)
      var pw = Math.max(1, slabWidth * scale)
      if (py < -slabHeight || py > height + slabHeight) return
      ctx.globalAlpha = alpha === undefined ? 1 : alpha
      ctx.fillStyle = color
      ctx.fillRect(px, py, pw, slabHeight - Math.max(1, scale))
      ctx.globalAlpha = 1
    }

    // A faint baseline anchors the tower without adding a playfield border.
    ctx.fillStyle = rgba(foreground, 0.09)
    ctx.fillRect(18, height - 24, width - 36, 1)

    for (var i = 0; i < game.slabs.length; i++) {
      var placed = game.slabs[i]
      var color = i === 0 ? rgba(foreground, 0.28) : (placed.perfect ? accent : rgba(accent, 0.72))
      slab(placed.x, i * Model.SLAB_HEIGHT, placed.width, color, 1)
    }

    if (game.status !== "gameover") {
      var activeY = game.slabs.length * Model.SLAB_HEIGHT
      slab(game.active.x, activeY, game.active.width, accent, 1)
    }

    for (var j = 0; j < fragments.length; j++) {
      var falling = fragments[j]
      slab(falling.x, falling.y, falling.width, rgba(foreground, falling.alpha), falling.alpha)
    }
  }
}
