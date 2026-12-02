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
  property int streak: 0
  property int bestStreak: 0
  property bool newHeightPr: false
  property bool newStreakPr: false
  property double lastTick: 0

  signal recordsRequested()
  signal runFinished(int primary, int secondary)

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("../../i18n")
  }

  function syncGame() {
    root.gameStatus = root.game.status
    root.score = root.game.score
    root.streak = root.game.streak
    root.bestStreak = root.game.bestStreak
  }

  function reset() {
    root.game = Model.createGame()
    root.syncGame()
    root.newHeightPr = false
    root.newStreakPr = false
    gameCanvas.reset()
  }

  function start() {
    root.game = Model.startGame()
    root.syncGame()
    root.newHeightPr = false
    root.newStreakPr = false
    gameCanvas.reset()
  }

  function act() {
    if (root.gameStatus === "running") root.dropNow()
    else root.start()
  }

  function dropNow() {
    var result = Model.drop(root.game)
    root.syncGame()
    if (!result) return
    if (result.fragment) gameCanvas.addFragment(result.fragment)
    if (result.kind === "miss" && root.score > 0)
      root.runFinished(root.score, root.bestStreak)
    gameCanvas.requestPaint()
  }

  function setRecordResult(result) {
    root.newHeightPr = result.newHeightPr === true
    root.newStreakPr = result.newStreakPr === true
  }

  function handleKey(event) {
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
    if (root.newHeightPr) return strings.t("game.newHeightPr")
    if (root.newStreakPr) return strings.t("game.newStreakPr")
    return strings.tn("game.bestStreak", root.bestStreak).arg(Commons.I18n.formatNumber(root.bestStreak))
  }

  Timer {
    interval: 16
    repeat: true
    running: root.active && (root.gameStatus === "running" || gameCanvas.hasFragments)
    onRunningChanged: root.lastTick = Date.now()
    onTriggered: {
      var now = Date.now()
      var dt = Math.min(0.05, Math.max(0, (now - root.lastTick) / 1000))
      root.lastTick = now
      if (root.gameStatus === "running") Model.tick(root.game, dt)
      gameCanvas.advance(dt)
    }
  }

  Core.GameSurface {
    id: surface
    anchors.fill: parent
    title: strings.t("menu.stack")
    score: root.score
    primaryPr: root.board.heightPr
    secondaryText: root.streak > 0
      ? strings.tn("game.streak", root.streak).arg(Commons.I18n.formatNumber(root.streak))
      : strings.t("game.height")
    secondaryAccent: root.streak > 1
    overlayVisible: root.gameStatus !== "running"
    overlayTitle: root.gameStatus === "ready" ? strings.t("game.readyTitle") : strings.t("game.gameOver")
    overlayMessage: root.gameStatus === "ready" ? strings.t("game.readyBody") : root.resultMessage()
    overlayHint: root.gameStatus === "ready" ? strings.t("game.startHint") : strings.t("game.playAgain")
    overlayAccent: root.gameStatus === "gameover" && (root.newHeightPr || root.newStreakPr)
    controlsText: strings.t("game.controls")
    onRecordsRequested: root.recordsRequested()
    onActivated: root.act()

    Board {
      id: gameCanvas
      anchors.fill: parent
      game: root.game
      accent: surface.accent
      foreground: surface.foreground
      decorativeMotion: Style.duration(180) > 0
    }
  }
}
