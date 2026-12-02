const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const vm = require('node:vm')

const context = vm.createContext({ console })
vm.runInContext(fs.readFileSync(path.join(__dirname, '../core/GameRegistry.js'), 'utf8'), context)
const strings = JSON.parse(fs.readFileSync(path.join(__dirname, '../i18n/en.json'), 'utf8'))

test('registered games have unique ids and existing components', () => {
  const games = context.games()
  assert.ok(games.length >= 2)
  const ids = new Set()
  for (const game of games) {
    assert.equal(context.validGameId(game.id), true)
    assert.equal(ids.has(game.id), false)
    ids.add(game.id)
    assert.equal(fs.existsSync(path.join(__dirname, '..', game.component)), true)
    assert.equal(context.gameById(game.id), game)
  }
  assert.equal(context.gameById('../missing'), null)
})

test('registered metadata has English strings and plural forms where needed', () => {
  for (const game of context.games()) {
    for (const key of ['titleKey', 'descriptionKey', 'primaryPrKey', 'secondaryPrKey', 'primaryRunKey', 'secondaryRunKey']) {
      const value = strings[game[key]]
      assert.ok(value, `${game.id}: missing ${game[key]}`)
    }
    for (const key of ['primaryRunKey', 'secondaryRunKey']) {
      assert.equal(typeof strings[game[key]], 'object')
      assert.ok(strings[game[key]].one)
      assert.ok(strings[game[key]].other)
    }
  }
})
