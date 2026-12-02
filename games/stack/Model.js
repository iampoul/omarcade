// Pure Stack rules. The shared score store lives in core/ScoreModel.js.
var PLAY_WIDTH = 320
var BASE_WIDTH = 190
var SLAB_HEIGHT = 12
var PERFECT_TOLERANCE = 6

function speedForScore(score) {
  return Math.min(270, 90 + Math.max(0, score) * 5)
}

function boundsForWidth(width) {
  var half = Math.max(0, (PLAY_WIDTH - width) / 2)
  return { left: -half, right: half }
}

function createGame() {
  var base = { x: -BASE_WIDTH / 2, width: BASE_WIDTH, perfect: false }
  return {
    status: "ready",
    score: 0,
    streak: 0,
    bestStreak: 0,
    slabs: [base],
    active: { x: base.x, width: base.width, direction: 1 }
  }
}

function spawnActive(game) {
  var previous = game.slabs[game.slabs.length - 1]
  var direction = game.score % 2 === 0 ? 1 : -1
  var bounds = boundsForWidth(previous.width)
  game.active = {
    x: direction > 0 ? bounds.left : bounds.right,
    width: previous.width,
    direction: direction
  }
}

function startGame() {
  var game = createGame()
  game.status = "running"
  spawnActive(game)
  return game
}

function tick(game, seconds) {
  if (!game || game.status !== "running") return game
  var dt = Math.max(0, Math.min(0.05, Number(seconds) || 0))
  var active = game.active
  var bounds = boundsForWidth(active.width)
  active.x += active.direction * speedForScore(game.score) * dt

  if (active.x < bounds.left) {
    active.x = bounds.left + (bounds.left - active.x)
    active.direction = 1
  } else if (active.x > bounds.right) {
    active.x = bounds.right - (active.x - bounds.right)
    active.direction = -1
  }
  return game
}

function drop(game) {
  if (!game || game.status !== "running") return null

  var active = game.active
  var previous = game.slabs[game.slabs.length - 1]
  var delta = active.x - previous.x
  var left = Math.max(active.x, previous.x)
  var right = Math.min(active.x + active.width, previous.x + previous.width)
  var overlap = Math.max(0, right - left)
  var worldY = game.slabs.length * SLAB_HEIGHT

  if (overlap <= 0) {
    game.status = "gameover"
    game.streak = 0
    return {
      kind: "miss",
      fragment: { x: active.x, y: worldY, width: active.width },
      height: game.score,
      bestStreak: game.bestStreak
    }
  }

  var perfect = Math.abs(delta) <= PERFECT_TOLERANCE
  var placed = {
    x: perfect ? previous.x : left,
    width: perfect ? previous.width : overlap,
    perfect: perfect
  }
  var fragment = null

  if (!perfect && active.width - overlap > 0.001) {
    fragment = {
      x: delta > 0 ? right : active.x,
      y: worldY,
      width: active.width - overlap
    }
  }

  game.slabs.push(placed)
  game.score += 1
  game.streak = perfect ? game.streak + 1 : 0
  game.bestStreak = Math.max(game.bestStreak, game.streak)
  spawnActive(game)

  return {
    kind: perfect ? "perfect" : "placed",
    fragment: fragment,
    placed: placed,
    height: game.score,
    bestStreak: game.bestStreak
  }
}
