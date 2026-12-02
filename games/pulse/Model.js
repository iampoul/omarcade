// Deterministic Pulse rules: stop the expanding ring inside the target band.
// Rendering and wall-clock time stay in QML.
var START_SPEED = 0.5
var MAX_SPEED = 1.15
var TARGET_MIN = 0.32
var TARGET_MAX = 0.72
var PERFECT_WINDOW = 0.03
var HIT_WINDOW = 0.075

function createGame(seed) {
  return {
    status: "ready",
    radius: 0,
    target: 0.55,
    speed: START_SPEED,
    score: 0,
    streak: 0,
    bestStreak: 0,
    lastKind: "",
    travelled: 0,
    rngState: (Number(seed) || 1) | 0
  }
}

function nextRandom(game) {
  var x = game.rngState | 0
  x ^= x << 13
  x ^= x >>> 17
  x ^= x << 5
  game.rngState = x | 0
  return (x >>> 0) / 4294967296
}

function placeTarget(game) {
  game.target = TARGET_MIN + nextRandom(game) * (TARGET_MAX - TARGET_MIN)
}

function startGame(seed) {
  var game = createGame(seed)
  if (game.rngState === 0) game.rngState = 1
  game.status = "running"
  placeTarget(game)
  return game
}

function tick(game, dt) {
  if (!game || game.status !== "running") return null
  var step = Math.max(0, Math.min(0.05, Number(dt) || 0))
  game.radius += game.speed * step
  game.travelled += step
  if (game.radius > game.target + HIT_WINDOW) {
    game.status = "gameover"
    game.lastKind = "miss"
    return { kind: "miss" }
  }
  return { kind: "tick" }
}

// -> { kind: "perfect" } | { kind: "hit" } | { kind: "miss" } | null
function pulse(game) {
  if (!game || game.status !== "running") return null
  var distance = Math.abs(game.radius - game.target)
  if (distance > HIT_WINDOW) {
    game.status = "gameover"
    game.lastKind = "miss"
    return { kind: "miss" }
  }

  var kind = distance <= PERFECT_WINDOW ? "perfect" : "hit"
  game.lastKind = kind
  game.score += 1
  if (kind === "perfect") {
    game.streak += 1
    game.bestStreak = Math.max(game.bestStreak, game.streak)
  } else {
    game.streak = 0
  }

  game.speed = Math.min(MAX_SPEED, START_SPEED + game.score * 0.035)
  game.radius = 0
  placeTarget(game)
  return { kind: kind }
}
