// Pure game and scoreboard rules. This file has no QML or DOM dependencies.
var PLAY_WIDTH = 320
var BASE_WIDTH = 190
var SLAB_HEIGHT = 18
var PERFECT_TOLERANCE = 6
var MAX_RUNS = 10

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

  // Reflect at the playfield edges. Clamped frames keep this to one bounce.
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

function emptyScores() {
  return { version: 1, heightPr: 0, streakPr: 0, runs: [] }
}

function validCount(value, maximum) {
  return typeof value === "number" && isFinite(value) && value >= 0 &&
    value <= maximum && Math.floor(value) === value
}

function normalizeRun(run) {
  if (!run || typeof run !== "object" || Array.isArray(run)) return null
  if (!validCount(run.height, 1000000) || !validCount(run.bestStreak, run.height)) return null
  if (typeof run.playedAt !== "string" || run.playedAt.length > 40) return null
  var time = Date.parse(run.playedAt)
  if (!isFinite(time)) return null
  return {
    height: run.height,
    bestStreak: run.bestStreak,
    playedAt: new Date(time).toISOString()
  }
}

function compareRuns(a, b) {
  if (a.height !== b.height) return b.height - a.height
  if (a.bestStreak !== b.bestStreak) return b.bestStreak - a.bestStreak
  if (a.playedAt < b.playedAt) return 1
  if (a.playedAt > b.playedAt) return -1
  return 0
}

function normalizeScores(value) {
  if (!value || typeof value !== "object" || Array.isArray(value) || value.version !== 1)
    throw new Error("Unsupported scoreboard")
  if (!validCount(value.heightPr, 1000000) || !validCount(value.streakPr, 1000000) || !Array.isArray(value.runs))
    throw new Error("Invalid scoreboard totals")
  if (value.runs.length > 1000) throw new Error("Scoreboard is too large")

  var runs = []
  for (var i = 0; i < value.runs.length; i++) {
    var run = normalizeRun(value.runs[i])
    if (!run) throw new Error("Invalid scoreboard run")
    runs.push(run)
  }
  runs.sort(compareRuns)
  runs = runs.slice(0, MAX_RUNS)

  var board = {
    version: 1,
    heightPr: value.heightPr,
    streakPr: value.streakPr,
    runs: runs
  }
  for (var j = 0; j < runs.length; j++) {
    board.heightPr = Math.max(board.heightPr, runs[j].height)
    board.streakPr = Math.max(board.streakPr, runs[j].bestStreak)
  }
  if (board.streakPr > board.heightPr)
    throw new Error("Impossible scoreboard streak")
  return board
}

function decodeScores(raw) {
  if (String(raw || "").trim() === "") return emptyScores()
  return normalizeScores(JSON.parse(raw))
}

function recordRun(value, height, bestStreak, playedAt) {
  var board = normalizeScores(value)
  if (!validCount(height, 1000000) || !validCount(bestStreak, height) || height === 0)
    return { board: board, newHeightPr: false, newStreakPr: false, recorded: false }

  var run = normalizeRun({ height: height, bestStreak: bestStreak, playedAt: playedAt })
  if (!run) throw new Error("Invalid completed run")

  var newHeightPr = height > board.heightPr
  var newStreakPr = bestStreak > board.streakPr
  board.heightPr = Math.max(board.heightPr, height)
  board.streakPr = Math.max(board.streakPr, bestStreak)
  board.runs.push(run)
  board.runs.sort(compareRuns)
  board.runs = board.runs.slice(0, MAX_RUNS)
  return {
    board: board,
    newHeightPr: newHeightPr,
    newStreakPr: newStreakPr,
    recorded: true
  }
}
