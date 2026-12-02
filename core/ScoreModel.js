// Shared, game-agnostic personal-record storage. Game ids become top-level keys.
var MAX_RUNS = 10
var MAX_GAMES = 32

function emptyScores() {
  return { version: 1, heightPr: 0, streakPr: 0, runs: [] }
}

function validCount(value, maximum) {
  return typeof value === "number" && isFinite(value) && value >= 0 &&
    value <= maximum && Math.floor(value) === value
}

function validGameId(value) {
  return typeof value === "string" && /^[a-z][a-z0-9-]{0,31}$/.test(value)
}

function normalizeRun(run) {
  if (!run || typeof run !== "object" || Array.isArray(run)) return null
  if (!validCount(run.height, 1000000) || !validCount(run.bestStreak, 1000000)) return null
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
  return board
}

function decodeScores(raw) {
  if (String(raw || "").trim() === "") return emptyScores()
  return normalizeScores(JSON.parse(raw))
}

function recordRun(value, height, bestStreak, playedAt) {
  var board = normalizeScores(value)
  if (!validCount(height, 1000000) || !validCount(bestStreak, 1000000) || height === 0)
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

function emptyStore() {
  return { version: 2 }
}

function normalizeStore(value) {
  if (!value || typeof value !== "object" || Array.isArray(value))
    throw new Error("Unsupported game score store")

  // Version 1 contained only Stack's board at the top level.
  if (value.version === 1)
    return { version: 2, stack: normalizeScores(value), snake: emptyScores() }
  if (value.version !== 2)
    throw new Error("Unsupported game score store")

  // Records from the old plugin name stay valid.
  if (value.omastack && !value.stack) {
    value = Object.assign({}, value, { stack: value.omastack })
    delete value.omastack
  }

  var store = { version: 2 }
  var count = 0
  for (var game in value) {
    if (game === "version") continue
    if (!validGameId(game)) throw new Error("Invalid game id in score store")
    count += 1
    if (count > MAX_GAMES) throw new Error("Too many games in score store")
    store[game] = normalizeScores(value[game])
  }
  return store
}

function decodeStore(raw) {
  if (String(raw || "").trim() === "") return emptyStore()
  return normalizeStore(JSON.parse(raw))
}

function recordStoreRun(value, game, height, secondary, playedAt) {
  var store = normalizeStore(value)
  if (!validGameId(game)) throw new Error("Invalid game id")
  if (!store[game]) {
    if (Object.keys(store).length > MAX_GAMES) throw new Error("Too many games in score store")
    store[game] = emptyScores()
  }
  var result = recordRun(store[game], height, secondary, playedAt)
  store[game] = result.board
  return {
    store: store,
    newHeightPr: result.newHeightPr,
    newStreakPr: result.newStreakPr,
    recorded: result.recorded
  }
}
