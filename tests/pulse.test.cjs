const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const vm = require('node:vm')

const context = vm.createContext({ console })
vm.runInContext(fs.readFileSync(path.join(__dirname, '../games/pulse/Model.js'), 'utf8'), context)
const P = context

function runningGame() {
  return P.startGame(11)
}

test('Pulse starts a running ring with a target band inside the field', () => {
  const game = runningGame()
  assert.equal(game.status, 'running')
  assert.equal(game.radius, 0)
  assert.ok(game.target >= P.TARGET_MIN && game.target <= P.TARGET_MAX)
  assert.equal(game.score, 0)
})

test('the ring expands over time and a slow frame is clamped', () => {
  const game = runningGame()
  game.target = 0.72
  P.tick(game, 0.05)
  const afterShort = game.radius
  assert.ok(Math.abs(afterShort - 0.05 * P.START_SPEED) < 1e-9)
  P.tick(game, 5)
  assert.ok(Math.abs(game.radius - afterShort - 0.05 * P.START_SPEED) < 1e-9)
})

test('a centered stop is perfect and keeps the streak', () => {
  const game = runningGame()
  game.target = 0.5
  game.radius = game.target - 0.01
  const result = P.pulse(game)
  assert.equal(result.kind, 'perfect')
  assert.equal(game.score, 1)
  assert.equal(game.streak, 1)
  assert.equal(game.bestStreak, 1)
  assert.equal(game.radius, 0)
})

test('a stop at the edge of the band scores but breaks the streak', () => {
  const game = runningGame()
  game.streak = 3
  game.bestStreak = 3
  game.target = 0.5
  game.radius = game.target - P.HIT_WINDOW + 0.001
  const result = P.pulse(game)
  assert.equal(result.kind, 'hit')
  assert.equal(game.score, 1)
  assert.equal(game.streak, 0)
  assert.equal(game.bestStreak, 3)
})

test('stopping outside the band ends the run', () => {
  const game = runningGame()
  game.target = 0.5
  game.radius = 0.1
  const result = P.pulse(game)
  assert.equal(result.kind, 'miss')
  assert.equal(game.status, 'gameover')
})

test('letting the ring pass the band ends the run', () => {
  const game = runningGame()
  game.target = 0.5
  game.radius = game.target + P.HIT_WINDOW + 0.001
  const result = P.tick(game, 0.05)
  assert.equal(result.kind, 'miss')
  assert.equal(game.status, 'gameover')
})

test('speed rises with the score but stays capped', () => {
  const game = runningGame()
  game.target = 0.5
  game.radius = 0.5
  P.pulse(game)
  assert.ok(game.speed > P.START_SPEED)
  assert.ok(Math.abs(game.speed - (P.START_SPEED + 0.035)) < 1e-9)

  game.score = 1000
  game.target = 0.5
  game.radius = 0.5
  P.pulse(game)
  assert.equal(game.speed, P.MAX_SPEED)
})

test('paused or finished games ignore ticks and stops', () => {
  const game = P.createGame(2)
  assert.equal(P.tick(game, 0.05), null)
  assert.equal(P.pulse(game), null)
})
