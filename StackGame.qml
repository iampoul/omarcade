import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

Item {
  id: root

  property string omarchyPath: Quickshell.env("OMARCHY_PATH")
  property var shell: null
  property var manifest: null

  readonly property string pluginId: "io.github.iampoul.omastack"
  property bool opened: false
  property string view: "game"
  property var game: Model.createGame()
  property string gameStatus: "ready"
  property int score: 0
  property int streak: 0
  property int bestStreak: 0
  property bool newHeightPr: false
  property bool newStreakPr: false
  property bool storageWarning: false
  property double lastTick: 0

  property color background: Commons.Color.menu.background
  property color foreground: Commons.Color.menu.text
  property color border: Commons.Color.menu.border
  property color scrim: Commons.Color.menu.scrim
  property color accent: Commons.Color.accent
  property string fontFamily: Style.font.menuFamily
  readonly property int cornerRadius: Style.cornerRadius
  property int cardWidth: Math.min(Style.space(410), panel.width - Style.gapsOut * 2)
  property int cardHeight: Math.min(Style.space(650), panel.height - Style.gapsOut * 2)

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  function syncGame() {
    root.gameStatus = root.game.status
    root.score = root.game.score
    root.streak = root.game.streak
    root.bestStreak = root.game.bestStreak
  }

  function resetGame() {
    root.game = Model.createGame()
    root.syncGame()
    root.newHeightPr = false
    root.newStreakPr = false
    root.storageWarning = false
    gameCanvas.reset()
  }

  function open(payloadJson) {
    root.view = "game"
    root.resetGame()
    root.opened = true
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.opened = false
  }

  function dismiss() {
    root.close()
    if (root.shell && typeof root.shell.hide === "function")
      root.shell.hide((root.manifest && root.manifest.id) || root.pluginId)
  }

  function toggle() {
    if (root.opened) root.dismiss()
    else root.open("{}")
  }

  function start() {
    root.game = Model.startGame()
    root.syncGame()
    root.newHeightPr = false
    root.newStreakPr = false
    root.storageWarning = false
    gameCanvas.reset()
    keyCatcher.forceActiveFocus()
  }

  function act() {
    if (root.view !== "game") return
    if (root.gameStatus === "running") root.dropNow()
    else root.start()
  }

  function dropNow() {
    var result = Model.drop(root.game)
    root.syncGame()
    if (!result) return
    if (result.fragment) gameCanvas.addFragment(result.fragment)

    if (result.kind === "miss" && root.score > 0) {
      var saved = scoreStore.record(root.score, root.bestStreak)
      root.newHeightPr = saved.newHeightPr === true
      root.newStreakPr = saved.newStreakPr === true
      root.storageWarning = saved.storageFailed === true
    }
    gameCanvas.requestPaint()
  }

  function toggleRecords() {
    root.view = root.view === "records" ? "game" : "records"
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function resultMessage() {
    if (root.storageWarning || scoreStore.unreadable) return strings.t("game.storageError")
    if (root.newHeightPr && root.newStreakPr) return strings.t("game.newBothPr")
    if (root.newHeightPr) return strings.t("game.newHeightPr")
    if (root.newStreakPr) return strings.t("game.newStreakPr")
    return strings.tn("game.bestStreak", root.bestStreak).arg(Commons.I18n.formatNumber(root.bestStreak))
  }

  function formatDate(value) {
    var date = new Date(value)
    return date.toLocaleDateString(Qt.locale(Commons.I18n.formatLocale), Locale.ShortFormat)
  }

  Scores {
    id: scoreStore
  }

  Timer {
    id: gameTimer
    interval: 16
    repeat: true
    running: root.opened && root.view === "game" && (root.gameStatus === "running" || gameCanvas.hasFragments)
    onRunningChanged: root.lastTick = Date.now()
    onTriggered: {
      var now = Date.now()
      var dt = Math.min(0.05, Math.max(0, (now - root.lastTick) / 1000))
      root.lastTick = now
      if (root.gameStatus === "running") Model.tick(root.game, dt)
      gameCanvas.advance(dt)
    }
  }

  OverlayWindow {
    id: panel
    shown: root.opened
    WlrLayershell.namespace: "omastack"

    Rectangle {
      anchors.fill: parent
      color: root.scrim
    }

    MouseArea {
      anchors.fill: parent
      onClicked: root.dismiss()
    }

    Rectangle {
      id: card
      width: root.cardWidth
      height: root.cardHeight
      anchors.centerIn: parent
      color: root.background
      border.color: root.border
      border.width: Math.max(1, Style.space(1))
      radius: root.cornerRadius

      MouseArea {
        anchors.fill: parent
        onClicked: {}
      }

      Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true
        Keys.priority: Keys.BeforeItem
        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Escape) {
            root.dismiss()
            event.accepted = true
          } else if (event.key === Qt.Key_R) {
            root.toggleRecords()
            event.accepted = true
          } else if ((event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !event.isAutoRepeat) {
            root.act()
            event.accepted = true
          }
        }
      }

      Item {
        id: gameView
        anchors.fill: parent
        visible: root.view === "game"

        Text {
          id: titleText
          x: Style.space(22)
          y: Style.space(18)
          textFormat: Text.PlainText
          text: strings.t("game.title")
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.title
          font.bold: true
          font.letterSpacing: 1.4
        }

        Text {
          id: prButton
          anchors.right: parent.right
          anchors.rightMargin: Style.space(22)
          anchors.verticalCenter: titleText.verticalCenter
          textFormat: Text.PlainText
          text: strings.t("game.pr").arg(Commons.I18n.formatNumber(scoreStore.board.heightPr))
          color: root.accent
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          font.bold: true

          MouseArea {
            anchors.fill: parent
            anchors.margins: -Style.space(10)
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggleRecords()
          }
        }

        Text {
          id: scoreText
          anchors.horizontalCenter: parent.horizontalCenter
          y: Style.space(58)
          textFormat: Text.PlainText
          text: Commons.I18n.formatNumber(root.score)
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.display
          font.bold: true
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          y: scoreText.y + scoreText.height + Style.space(1)
          textFormat: Text.PlainText
          text: root.streak > 0
            ? strings.tn("game.streak", root.streak).arg(Commons.I18n.formatNumber(root.streak))
            : strings.t("game.height")
          color: root.streak > 1 ? root.accent : Qt.alpha(root.foreground, 0.5)
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          font.bold: root.streak > 1
        }

        GameCanvas {
          id: gameCanvas
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.topMargin: Style.space(128)
          anchors.bottom: parent.bottom
          anchors.bottomMargin: Style.space(56)
          game: root.game
          accent: root.accent
          foreground: root.foreground
          surface: root.background
          decorativeMotion: Style.duration(180) > 0

          MouseArea {
            anchors.fill: parent
            onClicked: root.act()
          }
        }

        Rectangle {
          width: parent.width - Style.space(42)
          height: Style.space(136)
          anchors.centerIn: gameCanvas
          visible: root.gameStatus !== "running"
          color: Qt.alpha(root.background, 0.94)
          border.color: Qt.alpha(root.border, 0.65)
          border.width: 1
          radius: Math.min(root.cornerRadius, Style.space(12))

          Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: Style.space(14)
            spacing: Style.space(9)

            Text {
              width: parent.width
              textFormat: Text.PlainText
              horizontalAlignment: Text.AlignHCenter
              text: root.gameStatus === "ready" ? strings.t("game.readyTitle") : strings.t("game.gameOver")
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.heading
              font.bold: true
              wrap: Text.WordWrap
            }

            Text {
              width: parent.width
              textFormat: Text.PlainText
              horizontalAlignment: Text.AlignHCenter
              text: root.gameStatus === "ready" ? strings.t("game.readyBody") : root.resultMessage()
              color: root.gameStatus === "gameover" && (root.newHeightPr || root.newStreakPr) ? root.accent : Qt.alpha(root.foreground, 0.65)
              font.family: root.fontFamily
              font.pixelSize: Style.font.body
              wrap: Text.WordWrap
            }

            Text {
              width: parent.width
              textFormat: Text.PlainText
              horizontalAlignment: Text.AlignHCenter
              text: root.gameStatus === "ready" ? strings.t("game.startHint") : strings.t("game.playAgain")
              color: Qt.alpha(root.foreground, 0.45)
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              font.bold: true
              wrap: Text.WordWrap
            }
          }

          MouseArea {
            anchors.fill: parent
            onClicked: root.act()
          }
        }

        Text {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          anchors.bottomMargin: Style.space(20)
          textFormat: Text.PlainText
          horizontalAlignment: Text.AlignHCenter
          text: strings.t("game.controls")
          color: Qt.alpha(root.foreground, 0.4)
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
      }

      Item {
        id: recordsView
        anchors.fill: parent
        visible: root.view === "records"

        Text {
          id: recordsTitle
          x: Style.space(22)
          y: Style.space(18)
          textFormat: Text.PlainText
          text: strings.t("game.records")
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.title
          font.bold: true
        }

        Text {
          anchors.right: parent.right
          anchors.rightMargin: Style.space(22)
          anchors.verticalCenter: recordsTitle.verticalCenter
          textFormat: Text.PlainText
          text: "R  ←"
          color: root.accent
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          font.bold: true

          MouseArea {
            anchors.fill: parent
            anchors.margins: -Style.space(10)
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggleRecords()
          }
        }

        Rectangle {
          id: heightPrCard
          x: Style.space(22)
          y: Style.space(70)
          width: (parent.width - Style.space(54)) / 2
          height: Style.space(88)
          color: Qt.alpha(root.foreground, 0.035)
          border.color: Qt.alpha(root.border, 0.55)
          border.width: 1
          radius: Math.min(root.cornerRadius, Style.space(10))

          Column {
            anchors.centerIn: parent
            spacing: Style.space(5)
            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              textFormat: Text.PlainText
              text: strings.t("game.heightPr")
              color: Qt.alpha(root.foreground, 0.55)
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              textFormat: Text.PlainText
              text: scoreStore.board.heightPr > 0 ? Commons.I18n.formatNumber(scoreStore.board.heightPr) : strings.t("game.emptyPr")
              color: root.accent
              font.family: root.fontFamily
              font.pixelSize: Style.font.heading
              font.bold: true
            }
          }
        }

        Rectangle {
          id: streakPrCard
          x: heightPrCard.x + heightPrCard.width + Style.space(10)
          y: heightPrCard.y
          width: heightPrCard.width
          height: heightPrCard.height
          color: heightPrCard.color
          border.color: heightPrCard.border.color
          border.width: 1
          radius: heightPrCard.radius

          Column {
            anchors.centerIn: parent
            spacing: Style.space(5)
            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              textFormat: Text.PlainText
              text: strings.t("game.streakPr")
              color: Qt.alpha(root.foreground, 0.55)
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              textFormat: Text.PlainText
              text: scoreStore.board.streakPr > 0 ? Commons.I18n.formatNumber(scoreStore.board.streakPr) : strings.t("game.emptyPr")
              color: root.accent
              font.family: root.fontFamily
              font.pixelSize: Style.font.heading
              font.bold: true
            }
          }
        }

        Text {
          id: topRunsLabel
          x: Style.space(22)
          y: Style.space(180)
          textFormat: Text.PlainText
          text: strings.t("game.topRuns")
          color: Qt.alpha(root.foreground, 0.45)
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          font.bold: true
        }

        ListView {
          id: runsList
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.leftMargin: Style.space(22)
          anchors.rightMargin: Style.space(22)
          anchors.top: parent.top
          anchors.topMargin: Style.space(208)
          anchors.bottom: parent.bottom
          anchors.bottomMargin: Style.space(64)
          clip: true
          spacing: Style.space(3)
          model: scoreStore.board.runs
          interactive: contentHeight > height

          delegate: Rectangle {
            width: runsList.width
            height: Style.space(38)
            color: index % 2 === 0 ? Qt.alpha(root.foreground, 0.025) : "transparent"
            radius: Math.min(root.cornerRadius, Style.space(5))

            Text {
              x: Style.space(9)
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: Commons.I18n.formatNumber(index + 1)
              color: index === 0 ? root.accent : Qt.alpha(root.foreground, 0.4)
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              font.bold: index === 0
            }
            Text {
              x: Style.space(43)
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: strings.tn("game.rankHeight", modelData.height).arg(Commons.I18n.formatNumber(modelData.height))
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.body
              font.bold: index === 0
            }
            Text {
              x: Style.space(150)
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: strings.tn("game.rankStreak", modelData.bestStreak).arg(Commons.I18n.formatNumber(modelData.bestStreak))
              color: Qt.alpha(root.foreground, 0.5)
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
            Text {
              anchors.right: parent.right
              anchors.rightMargin: Style.space(9)
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: root.formatDate(modelData.playedAt)
              color: Qt.alpha(root.foreground, 0.35)
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
          }
        }

        Text {
          anchors.centerIn: runsList
          visible: scoreStore.board.runs.length === 0
          textFormat: Text.PlainText
          text: strings.t("game.noRuns")
          color: Qt.alpha(root.foreground, 0.45)
          font.family: root.fontFamily
          font.pixelSize: Style.font.body
        }

        Text {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          anchors.bottomMargin: Style.space(20)
          textFormat: Text.PlainText
          horizontalAlignment: Text.AlignHCenter
          text: strings.t("game.recordsControls")
          color: Qt.alpha(root.foreground, 0.4)
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
      }
    }
  }
}
