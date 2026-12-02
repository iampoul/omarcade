const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const vm = require('node:vm')

const context = vm.createContext({ console })
for (const file of ['core/ScoreModel.js', 'games/stack/Model.js'])
  vm.runInContext(fs.readFileSync(path.join(__dirname, '..', file), 'utf8'), context)
const M = context

function runningGame() {
  return M.startGame()
}

function dropAt(game, x) {
  game.active.x = x
  return M.drop(game)
}

test('a new game is ready and starts with one base slab', () => {
  const ready = M.createGame()
  assert.equal(ready.status, 'ready')
  assert.equal(ready.score, 0)
  assert.equal(ready.slabs.length, 1)
  const game = M.startGame()
  assert.equal(game.status, 'running')
  assert.equal(game.active.width, M.BASE_WIDTH)
  assert.equal(game.active.direction, 1)
})

test('movement is frame-rate independent within the frame clamp', () => {
  const a = runningGame()
  const b = runningGame()
  const start = a.active.x
  M.tick(a, 0.02)
  for (let i = 0; i < 2; i++) M.tick(b, 0.01)
  assert.ok(Math.abs(a.active.x - b.active.x) < 1e-9)
  assert.ok(a.active.x > start)
})

test('movement reflects at the playfield edge', () => {
  const game = runningGame()
  const bounds = M.boundsForWidth(game.active.width)
  game.active.x = bounds.right - 0.1
  M.tick(game, 0.01)
  assert.equal(game.active.direction, -1)
  assert.ok(game.active.x <= bounds.right)
})

test('large frame gaps are clamped', () => {
  const a = runningGame()
  const b = runningGame()
  M.tick(a, 10)
  M.tick(b, 0.05)
  assert.equal(a.active.x, b.active.x)
})

test('a centered drop is perfect and preserves the full slab', () => {
  const game = runningGame()
  const base = game.slabs[0]
  const result = dropAt(game, base.x + M.PERFECT_TOLERANCE)
  assert.equal(result.kind, 'perfect')
  assert.equal(result.fragment, null)
  assert.equal(game.score, 1)
  assert.equal(game.streak, 1)
  assert.equal(game.bestStreak, 1)
  assert.equal(game.slabs[1].width, base.width)
  assert.equal(game.slabs[1].x, base.x)
})

test('perfect streak accumulates and resets on a sloppy placement', () => {
  const game = runningGame()
  dropAt(game, game.slabs[0].x)
  dropAt(game, game.slabs[1].x)
  assert.equal(game.streak, 2)
  const result = dropAt(game, game.slabs[1].x + 30)
  assert.equal(result.kind, 'placed')
  assert.equal(game.streak, 0)
  assert.equal(game.bestStreak, 2)
})

test('right overhang is cut from the right side', () => {
  const game = runningGame()
  const base = game.slabs[0]
  const result = dropAt(game, base.x + 30)
  assert.equal(result.placed.x, base.x + 30)
  assert.equal(result.placed.width, base.width - 30)
  assert.equal(result.fragment.x, base.x + base.width)
  assert.equal(result.fragment.width, 30)
})

test('left overhang is cut from the left side', () => {
  const game = runningGame()
  const base = game.slabs[0]
  const result = dropAt(game, base.x - 25)
  assert.equal(result.placed.x, base.x)
  assert.equal(result.placed.width, base.width - 25)
  assert.equal(result.fragment.x, base.x - 25)
  assert.equal(result.fragment.width, 25)
})

test('a complete miss ends the run without adding a slab', () => {
  const game = runningGame()
  const result = dropAt(game, 10000)
  assert.equal(result.kind, 'miss')
  assert.equal(game.status, 'gameover')
  assert.equal(game.score, 0)
  assert.equal(game.slabs.length, 1)
  assert.equal(M.drop(game), null)
})

test('speed rises gently and is capped', () => {
  assert.equal(M.speedForScore(0), 90)
  assert.ok(M.speedForScore(10) > M.speedForScore(0))
  assert.equal(M.speedForScore(1000), 270)
})

test('first completed run sets both PRs and enters the leaderboard', () => {
  const result = M.recordRun(M.emptyScores(), 12, 4, '2026-12-01T12:00:00.000Z')
  assert.equal(result.recorded, true)
  assert.equal(result.newHeightPr, true)
  assert.equal(result.newStreakPr, true)
  assert.equal(result.board.heightPr, 12)
  assert.equal(result.board.streakPr, 4)
  assert.equal(result.board.runs.length, 1)
})

test('equal or lower results do not become PRs', () => {
  const first = M.recordRun(M.emptyScores(), 12, 4, '2026-12-01T12:00:00.000Z').board
  const result = M.recordRun(first, 12, 3, '2026-12-01T12:01:00.000Z')
  assert.equal(result.newHeightPr, false)
  assert.equal(result.newStreakPr, false)
  assert.equal(result.board.runs.length, 2)
})

test('leaderboard sorts by height, streak, then newest and keeps ten', () => {
  let board = M.emptyScores()
  for (let i = 1; i <= 12; i++) {
    board = M.recordRun(board, i, 0, `2026-12-01T12:${String(i).padStart(2, '0')}:00.000Z`).board
  }
  assert.equal(board.runs.length, 10)
  assert.equal(board.runs[0].height, 12)
  assert.equal(board.runs[9].height, 3)
  assert.equal(board.heightPr, 12)

  const tied = M.recordRun(M.emptyScores(), 8, 2, '2026-12-01T12:00:00.000Z').board
  const result = M.recordRun(tied, 8, 2, '2026-12-01T13:00:00.000Z').board
  assert.equal(result.runs[0].playedAt, '2026-12-01T13:00:00.000Z')
})

test('all-time streak PR survives after its run leaves the top ten', () => {
  let board = M.recordRun(M.emptyScores(), 40, 20, '2026-01-01T00:00:00.000Z').board
  for (let i = 0; i < 10; i++) {
    board = M.recordRun(board, 50 + i, 1, `2026-02-${String(i + 1).padStart(2, '0')}T00:00:00.000Z`).board
  }
  assert.equal(board.runs.some(run => run.height === 40), false)
  assert.equal(board.heightPr, 50 + 9)
  assert.equal(board.streakPr, 20)
})

test('zero-height runs are not recorded', () => {
  const result = M.recordRun(M.emptyScores(), 0, 0, '2026-12-01T12:00:00.000Z')
  assert.equal(result.recorded, false)
  assert.equal(result.board.runs.length, 0)
})

test('empty score storage decodes to a fresh board', () => {
  assert.deepEqual(M.decodeScores(''), M.emptyScores())
  assert.deepEqual(M.decodeScores(' \n'), M.emptyScores())
})

test('scoreboard round trip normalizes timestamps and ordering', () => {
  const board = M.recordRun(M.emptyScores(), 4, 2, '2026-12-01T12:00:00Z').board
  const decoded = M.decodeScores(JSON.stringify(board))
  assert.equal(decoded.runs[0].playedAt, '2026-12-01T12:00:00.000Z')
  assert.deepEqual(decoded, board)
})

test('malformed scoreboards are rejected', () => {
  assert.throws(() => M.decodeScores('{broken'))
  assert.throws(() => M.decodeScores('{"version":2,"heightPr":0,"streakPr":0,"runs":[]}'))
  assert.throws(() => M.decodeScores('{"version":1,"heightPr":-1,"streakPr":0,"runs":[]}'))
  assert.throws(() => M.decodeScores('{"version":1,"heightPr":1,"streakPr":0,"runs":[{"height":1,"bestStreak":1,"playedAt":"not-a-date"}]}'))
})

test('secondary records may exceed the primary score for other games', () => {
  const result = M.recordRun(M.emptyScores(), 3, 7, '2026-12-01T12:00:00.000Z')
  assert.equal(result.board.heightPr, 3)
  assert.equal(result.board.streakPr, 7)
  assert.equal(M.decodeScores(JSON.stringify(result.board)).runs[0].bestStreak, 7)
})
