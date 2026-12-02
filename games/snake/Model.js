// Deterministic, grid-based Snake rules. Rendering and wall-clock time stay in QML.
var GRID = 21
var START_LENGTH = 4

function tickMs(score) {
  return Math.max(85, 180 - Math.max(0, score) * 4)
}

function createGame(seed) {
  var center = Math.floor(GRID / 2)
  var snake = []
  for (var i = 0; i < START_LENGTH; i++)
    snake.push({ x: center - i, y: center })
  return {
    status: "ready",
    snake: snake,
    direction: { x: 1, y: 0 },
    queuedDirection: { x: 1, y: 0 },
    food: { x: center + 5, y: center },
    score: 0,
    longest: START_LENGTH,
    rngState: (Number(seed) || 1) | 0
  }
}

function startGame(seed) {
  var game = createGame(seed)
  if (game.rngState === 0) game.rngState = 1
  game.status = "running"
  placeFood(game)
  return game
}

function turn(game, x, y) {
  if (!game || game.status !== "running") return false
  if (x === game.direction.x && y === game.direction.y) return true
  if (x === -game.direction.x && y === -game.direction.y) return false
  game.queuedDirection = { x: x, y: y }
  return true
}

function sameCell(a, b) {
  return a.x === b.x && a.y === b.y
}

function nextRandom(game) {
  var x = game.rngState | 0
  x ^= x << 13
  x ^= x >>> 17
  x ^= x << 5
  game.rngState = x | 0
  return (x >>> 0) / 4294967296
}

function containsCell(snake, cell) {
  for (var i = 0; i < snake.length; i++) {
    if (sameCell(snake[i], cell)) return true
  }
  return false
}

function placeFood(game) {
  if (game.snake.length >= GRID * GRID) {
    game.food = null
    game.status = "gameover"
    return false
  }

  for (var attempt = 0; attempt < 100; attempt++) {
    var cell = {
      x: Math.floor(nextRandom(game) * GRID),
      y: Math.floor(nextRandom(game) * GRID)
    }
    if (!containsCell(game.snake, cell)) {
      game.food = cell
      return true
    }
  }

  // Deterministic fallback also guarantees a full board cannot loop forever.
  for (var y = 0; y < GRID; y++) {
    for (var x = 0; x < GRID; x++) {
      var candidate = { x: x, y: y }
      if (!containsCell(game.snake, candidate)) {
        game.food = candidate
        return true
      }
    }
  }
  game.food = null
  game.status = "gameover"
  return false
}

function step(game) {
  if (!game || game.status !== "running") return null
  game.direction = game.queuedDirection
  var head = game.snake[0]
  var next = {
    x: head.x + game.direction.x,
    y: head.y + game.direction.y
  }

  if (next.x < 0 || next.x >= GRID || next.y < 0 || next.y >= GRID) {
    game.status = "gameover"
    return { kind: "gameover", reason: "wall" }
  }

  var eating = game.food && sameCell(next, game.food)
  // The tail vacates its cell on a normal move, but remains while growing.
  var collisionLength = game.snake.length - (eating ? 0 : 1)
  for (var i = 0; i < collisionLength; i++) {
    if (sameCell(next, game.snake[i])) {
      game.status = "gameover"
      return { kind: "gameover", reason: "self" }
    }
  }

  game.snake.unshift(next)
  if (eating) {
    game.score += 1
    game.longest = Math.max(game.longest, game.snake.length)
    if (!placeFood(game)) return { kind: "complete", reason: "full" }
    return { kind: "ate" }
  }

  game.snake.pop()
  return { kind: "moved" }
}
