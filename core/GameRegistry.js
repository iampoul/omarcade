// The only registration step for a new game. UI and scores use this metadata.
var GAME_LIST = [
  {
    id: "stack",
    component: "games/stack/Game.qml",
    titleKey: "menu.stack",
    descriptionKey: "menu.stackBody",
    primaryPrKey: "game.heightPr",
    secondaryPrKey: "game.streakPr",
    primaryRunKey: "game.rankHeight",
    secondaryRunKey: "game.rankStreak"
  },
  {
    id: "snake",
    component: "games/snake/Game.qml",
    titleKey: "menu.snake",
    descriptionKey: "menu.snakeBody",
    primaryPrKey: "snake.scorePr",
    secondaryPrKey: "snake.lengthPr",
    primaryRunKey: "snake.rankScore",
    secondaryRunKey: "snake.rankLength"
  },
  {
    id: "pulse",
    component: "games/pulse/Game.qml",
    titleKey: "menu.pulse",
    descriptionKey: "menu.pulseBody",
    primaryPrKey: "pulse.scorePr",
    secondaryPrKey: "pulse.streakPr",
    primaryRunKey: "pulse.rankScore",
    secondaryRunKey: "pulse.rankStreak"
  }
]

function games() {
  return GAME_LIST
}

function gameById(id) {
  for (var i = 0; i < GAME_LIST.length; i++) {
    if (GAME_LIST[i].id === id) return GAME_LIST[i]
  }
  return null
}

function validGameId(id) {
  return typeof id === "string" && /^[a-z][a-z0-9-]{0,31}$/.test(id)
}
