const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const vm = require('node:vm')

const context = vm.createContext({ console })
vm.runInContext(fs.readFileSync(path.join(__dirname, '../games/template/Model.js'), 'utf8'), context)

test('template example starts, scores, and reaches a completed run', () => {
  const game = context.startGame()
  for (let i = 0; i < context.WIN_SCORE; i++) context.act(game)
  assert.equal(game.status, 'gameover')
  assert.equal(game.score, context.WIN_SCORE)
  assert.equal(game.secondary, context.WIN_SCORE)
})
