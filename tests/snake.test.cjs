const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const vm = require('node:vm')

function load(file) {
  const context = vm.createContext({ console })
  vm.runInContext(fs.readFileSync(path.join(__dirname, '..', file), 'utf8'), context)
  return context
}

const S = load('games/snake/Model.js')
const M = load('core/ScoreModel.js')
const at = '2026-12-01T12:00:00.000Z'
const plain = value => JSON.parse(JSON.stringify(value))

test('Snake starts with four segments and moves without growing', () => {
  const game = S.startGame(42)
  const length = game.snake.length
  const head = { ...game.snake[0] }
  const result = S.step(game)
  assert.equal(result.kind, 'moved')
  assert.equal(game.snake.length, length)
  assert.equal(game.snake[0].x, head.x + 1)
  assert.equal(game.snake[0].y, head.y)
  assert.equal(game.score, 0)
})

test('eating fruit grows the snake and places food off its body', () => {
  const game = S.startGame(42)
  game.food = { x: game.snake[0].x + 1, y: game.snake[0].y }
  const result = S.step(game)
  assert.equal(result.kind, 'ate')
  assert.equal(game.score, 1)
  assert.equal(game.snake.length, S.START_LENGTH + 1)
  assert.equal(game.longest, S.START_LENGTH + 1)
  assert.equal(S.containsCell(game.snake, game.food), false)
})

test('direct reversal is rejected but a perpendicular turn is queued', () => {
  const game = S.startGame(42)
  assert.equal(S.turn(game, -1, 0), false)
  assert.deepEqual(plain(game.queuedDirection), { x: 1, y: 0 })
  assert.equal(S.turn(game, 0, -1), true)
  assert.deepEqual(plain(game.queuedDirection), { x: 0, y: -1 })
  S.step(game)
  assert.deepEqual(plain(game.direction), { x: 0, y: -1 })
})

test('rapid input cannot reverse through a queued perpendicular turn', () => {
  const game = S.startGame(42)
  assert.equal(S.turn(game, 0, -1), true)
  assert.equal(S.turn(game, -1, 0), false)
  assert.deepEqual(plain(game.queuedDirection), { x: 0, y: -1 })
})

test('hitting a wall ends the run', () => {
  const game = S.startGame(42)
  game.snake = [{ x: 0, y: 5 }, { x: 1, y: 5 }, { x: 2, y: 5 }, { x: 3, y: 5 }]
  game.direction = { x: -1, y: 0 }
  game.queuedDirection = { x: -1, y: 0 }
  const result = S.step(game)
  assert.equal(result.kind, 'gameover')
  assert.equal(result.reason, 'wall')
  assert.equal(game.status, 'gameover')
})

test('hitting the body ends the run', () => {
  const game = S.startGame(42)
  game.snake = [
    { x: 5, y: 5 }, { x: 6, y: 5 }, { x: 6, y: 4 },
    { x: 5, y: 4 }, { x: 4, y: 4 }
  ]
  game.direction = { x: -1, y: 0 }
  game.queuedDirection = { x: -1, y: 0 }
  game.food = { x: 0, y: 0 }
  assert.equal(S.turn(game, 0, -1), true)
  const result = S.step(game)
  assert.equal(result.kind, 'gameover')
  assert.equal(result.reason, 'self')
})

test('moving into the departing tail cell is allowed', () => {
  const game = S.startGame(42)
  game.snake = [{ x: 5, y: 5 }, { x: 5, y: 6 }, { x: 4, y: 6 }, { x: 4, y: 5 }]
  game.direction = { x: -1, y: 0 }
  game.queuedDirection = { x: -1, y: 0 }
  game.food = { x: 0, y: 0 }
  const result = S.step(game)
  assert.equal(result.kind, 'moved')
  assert.deepEqual(plain(game.snake[0]), { x: 4, y: 5 })
})

test('Snake speed rises gently and is capped', () => {
  assert.equal(S.tickMs(0), 180)
  assert.ok(S.tickMs(10) < S.tickMs(0))
  assert.equal(S.tickMs(1000), 85)
})

test('version 1 scores migrate as Stack records and leave Snake empty', () => {
  const old = M.recordRun(M.emptyScores(), 18, 3, at).board
  const store = M.decodeStore(JSON.stringify(old))
  assert.equal(store.version, 2)
  assert.equal(store.stack.heightPr, 18)
  assert.equal(store.stack.streakPr, 3)
  assert.equal(store.stack.runs.length, 1)
  assert.deepEqual(store.snake, M.emptyScores())
})

test('Stack and Snake records update independently', () => {
  let store = M.emptyStore()
  let result = M.recordStoreRun(store, 'stack', 18, 3, at)
  store = result.store
  result = M.recordStoreRun(store, 'snake', 7, 11, '2026-12-01T13:00:00.000Z')
  assert.equal(result.newHeightPr, true)
  assert.equal(result.newStreakPr, true)
  assert.equal(result.store.stack.heightPr, 18)
  assert.equal(result.store.stack.streakPr, 3)
  assert.equal(result.store.snake.heightPr, 7)
  assert.equal(result.store.snake.streakPr, 11)
  assert.equal(result.store.snake.runs[0].bestStreak, 11)
})

test('version 2 store round trips and accepts newly registered game ids', () => {
  const store = M.recordStoreRun(M.emptyStore(), 'snake', 2, 6, at).store
  assert.deepEqual(M.decodeStore(JSON.stringify(store)), store)
  const expanded = M.recordStoreRun(store, 'pong', 3, 3, at).store
  assert.equal(expanded.pong.heightPr, 3)
  assert.deepEqual(M.decodeStore(JSON.stringify(expanded)), expanded)
  assert.throws(() => M.recordStoreRun(store, '../bad', 2, 2, at), /Invalid game id/)
})
