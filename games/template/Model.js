// Replace this tiny example with deterministic rules for your game.
var WIN_SCORE = 10

function createGame() {
  return { status: "ready", score: 0, secondary: 0 }
}

function startGame() {
  return { status: "running", score: 0, secondary: 0 }
}

function act(game) {
  if (game.status !== "running") return
  game.score += 1
  game.secondary = game.score
  if (game.score >= WIN_SCORE) game.status = "gameover"
}
