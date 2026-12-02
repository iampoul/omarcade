import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../core" as Core
import "../../core/ScoreModel.js" as ScoreModel
import "Model.js" as Model

Item {
  id: root

  property bool active: false
  property var board: ScoreModel.emptyScores()
  property bool storageUnavailable: false
  property var game: Model.createGame()
  property string gameStatus: "ready"
  property int score: 0
  property int longest: Model.START_LENGTH
  property bool newHeightPr: false
  property bool newStreakPr: false

  signal recordsRequested()
  signal runFinished(int primary, int secondary)

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("../../i18n")
  }

  function syncGame() {
    root.gameStatus = root.game.status
    root.score = root.game.score
    root.longest = root.game.longest
  }

  function reset() {
    root.game = Model.createGame()
    root.syncGame()
    root.newHeightPr = false
    root.newStreakPr = false
    snakeCanvas.requestPaint()
  }

  function start() {
    root.game = Model.startGame(Date.now())
    root.syncGame()
    root.newHeightPr = false
    root.newStreakPr = false
    snakeCanvas.requestPaint()
  }

  function act() {
    if (root.gameStatus !== "running") root.start()
  }

  function setRecordResult(result) {
    root.newHeightPr = result.newHeightPr === true
    root.newStreakPr = result.newStreakPr === true
  }

  function directionKey(event) {
    if (event.key === Qt.Key_Left || event.key === Qt.Key_A) return { x: -1, y: 0 }
    if (event.key === Qt.Key_Right || event.key === Qt.Key_D) return { x: 1, y: 0 }
    if (event.key === Qt.Key_Up || event.key === Qt.Key_W) return { x: 0, y: -1 }
    if (event.key === Qt.Key_Down || event.key === Qt.Key_S) return { x: 0, y: 1 }
    return null
  }

  function handleKey(event) {
    var direction = root.directionKey(event)
    if (direction) {
      if (root.gameStatus === "ready") root.start()
      if (root.gameStatus === "running")
        Model.turn(root.game, direction.x, direction.y)
      event.accepted = true
      return true
    }
    if ((event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !event.isAutoRepeat) {
      root.act()
      event.accepted = true
      return true
    }
    return false
  }

  function resultMessage() {
    if (root.storageUnavailable) return strings.t("game.storageError")
    if (root.newHeightPr && root.newStreakPr) return strings.t("game.newBothPr")
    if (root.newHeightPr) return strings.t("snake.newScorePr")
    if (root.newStreakPr) return strings.t("snake.newLengthPr")
    return strings.t("snake.bestLength").arg(Commons.I18n.formatNumber(root.longest))
  }

  Timer {
    interval: Model.tickMs(root.score)
    repeat: true
    running: root.active && root.gameStatus === "running"
    onTriggered: {
      Model.step(root.game)
      root.syncGame()
      snakeCanvas.requestPaint()
      if (root.gameStatus === "gameover") root.runFinished(root.score, root.longest)
    }
  }

  Core.GameSurface {
    id: surface
    anchors.fill: parent
    title: strings.t("snake.title")
    score: root.score
    primaryPr: root.board.heightPr
    secondaryText: strings.t("snake.length").arg(Commons.I18n.formatNumber(root.longest))
    overlayVisible: root.gameStatus !== "running"
    overlayTitle: root.gameStatus === "ready" ? strings.t("snake.readyTitle") : strings.t("snake.gameOver")
    overlayMessage: root.gameStatus === "ready" ? strings.t("snake.readyBody") : root.resultMessage()
    overlayHint: root.gameStatus === "ready" ? strings.t("snake.startHint") : strings.t("snake.playAgain")
    overlayAccent: root.gameStatus === "gameover" && (root.newHeightPr || root.newStreakPr)
    controlsText: strings.t("snake.controls")
    onRecordsRequested: root.recordsRequested()
    onActivated: root.act()

    Board {
      id: snakeCanvas
      anchors.fill: parent
      game: root.game
      accent: surface.accent
      foreground: surface.foreground
    }
  }
}
