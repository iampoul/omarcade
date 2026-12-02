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
  property string lastKind: ""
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
    root.lastKind = root.game.lastKind
  }

  function reset() {
    root.game = Model.createGame()
    root.syncGame()
    root.newHeightPr = false
    root.newStreakPr = false
    pulseCanvas.requestPaint()
  }

  function start() {
    root.game = Model.startGame(Date.now())
    root.syncGame()
    root.newHeightPr = false
    root.newStreakPr = false
    pulseCanvas.requestPaint()
  }

  function act() {
    if (root.gameStatus !== "running") {
      root.start()
      return
    }
    Model.pulse(root.game)
    root.syncGame()
    pulseCanvas.requestPaint()
    if (root.gameStatus === "gameover") root.finish()
  }

  function finish() {
    if (root.score > 0) root.runFinished(root.score, root.bestStreak)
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
    if (root.newHeightPr) return strings.t("pulse.newScorePr")
    if (root.newStreakPr) return strings.t("pulse.newStreakPr")
    return strings.tn("pulse.bestStreak", root.bestStreak).arg(Commons.I18n.formatNumber(root.bestStreak))
  }

  Timer {
    interval: 16
    repeat: true
    running: root.active && root.gameStatus === "running"
    onRunningChanged: root.lastTick = Date.now()
    onTriggered: {
      var now = Date.now()
      var dt = Math.min(0.05, Math.max(0, (now - root.lastTick) / 1000))
      root.lastTick = now
      var result = Model.tick(root.game, dt)
      root.syncGame()
      pulseCanvas.requestPaint()
      if (result && result.kind === "miss") root.finish()
    }
  }

  Core.GameSurface {
    id: surface
    anchors.fill: parent
    title: strings.t("pulse.title")
    score: root.score
    primaryPr: root.board.heightPr
    secondaryText: root.streak > 0
      ? strings.tn("pulse.streak", root.streak).arg(Commons.I18n.formatNumber(root.streak))
      : strings.t("pulse.target")
    secondaryAccent: root.streak > 1
    overlayVisible: root.gameStatus !== "running"
    overlayTitle: root.gameStatus === "ready" ? strings.t("pulse.readyTitle") : strings.t("pulse.gameOver")
    overlayMessage: root.gameStatus === "ready" ? strings.t("pulse.readyBody") : root.resultMessage()
    overlayHint: root.gameStatus === "ready" ? strings.t("pulse.startHint") : strings.t("pulse.playAgain")
    overlayAccent: root.gameStatus === "gameover" && (root.newHeightPr || root.newStreakPr)
    controlsText: strings.t("pulse.controls")
    onRecordsRequested: root.recordsRequested()
    onActivated: root.act()

    Board {
      id: pulseCanvas
      anchors.fill: parent
      game: root.game
      accent: surface.accent
      foreground: surface.foreground
    }
  }
}
