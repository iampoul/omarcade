import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../core" as Core
import "../../core/ScoreModel.js" as ScoreModel
import "Model.js" as Model

// Copy this directory, rename it, and replace the example rules and strings.
Item {
  id: root

  property bool active: false
  property var board: ScoreModel.emptyScores()
  property bool storageUnavailable: false
  property var game: Model.createGame()
  property string gameStatus: "ready"
  property int score: 0
  property int secondary: 0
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
    root.secondary = root.game.secondary
  }

  function reset() {
    root.game = Model.createGame()
    root.syncGame()
    root.newHeightPr = false
    root.newStreakPr = false
    gameCanvas.requestPaint()
  }

  function start() {
    root.game = Model.startGame()
    root.syncGame()
    root.newHeightPr = false
    root.newStreakPr = false
    gameCanvas.requestPaint()
  }

  function act() {
    if (root.gameStatus !== "running") root.start()
    else {
      Model.act(root.game)
      root.syncGame()
      gameCanvas.requestPaint()
      if (root.gameStatus === "gameover") root.runFinished(root.score, root.secondary)
    }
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

  Core.GameSurface {
    id: surface
    anchors.fill: parent
    title: strings.t("template.title")
    score: root.score
    primaryPr: root.board.heightPr
    secondaryText: strings.t("template.secondary").arg(Commons.I18n.formatNumber(root.secondary))
    overlayVisible: root.gameStatus !== "running"
    overlayTitle: root.gameStatus === "ready" ? strings.t("template.readyTitle") : strings.t("template.gameOver")
    overlayMessage: root.gameStatus === "ready" ? strings.t("template.readyBody") : strings.t("template.result")
    overlayHint: strings.t("template.hint")
    overlayAccent: root.newHeightPr || root.newStreakPr
    controlsText: strings.t("template.controls")
    onRecordsRequested: root.recordsRequested()
    onActivated: root.act()

    Board {
      id: gameCanvas
      anchors.fill: parent
      game: root.game
      accent: surface.accent
      foreground: surface.foreground
    }
  }
}
