import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "core" as Core
import "core/GameRegistry.js" as Registry

Item {
  id: root

  property var shell: null
  property var manifest: null

  readonly property string pluginId: "io.github.iampoul.omarcade"
  property bool opened: false
  property string view: "game"
  property string selectedGame: "menu"
  property int menuIndex: 0
  property bool storageWarning: false

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  function metadataFor(id) {
    return Registry.gameById(id)
  }

  function menuIndexFor(id) {
    var games = Registry.games()
    for (var i = 0; i < games.length; i++) {
      if (games[i].id === id) return i
    }
    return 0
  }

  function currentMetadata() {
    return root.metadataFor(root.selectedGame)
  }

  function currentBoard() {
    return scoreStore.boardFor(root.selectedGame)
  }

  function open(payloadJson) {
    var payload = ({})
    try { payload = JSON.parse(String(payloadJson || "{}")) || ({}) } catch (error) { payload = ({}) }
    var requested = payload.game ? root.metadataFor(String(payload.game)) : null

    root.view = "game"
    root.selectedGame = requested ? requested.id : "menu"
    root.menuIndex = requested ? root.menuIndexFor(requested.id) : 0
    root.storageWarning = false
    root.opened = true
    Qt.callLater(root.resetGames)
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

  function selectGame(id) {
    if (!root.metadataFor(id)) return
    root.selectedGame = id
    root.menuIndex = root.menuIndexFor(id)
    root.view = "game"
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function goBack() {
    if (root.view === "records") {
      root.view = "game"
    } else if (root.selectedGame !== "menu") {
      root.selectedGame = "menu"
    } else {
      root.dismiss()
    }
    Qt.callLater(function() { if (root.opened) keyCatcher.forceActiveFocus() })
  }

  function toggleRecords() {
    if (root.view === "records") {
      root.view = "game"
    } else {
      if (root.selectedGame === "menu") {
        var games = Registry.games()
        if (games.length > 0) root.selectedGame = games[root.menuIndex].id
      }
      root.view = "records"
    }
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function moveMenu(delta) {
    var count = Registry.games().length
    if (count === 0) return
    root.menuIndex = (root.menuIndex + delta + count) % count
    menuList.positionViewAtIndex(root.menuIndex, ListView.Contain)
  }

  function chooseHighlighted() {
    var games = Registry.games()
    if (games.length > 0) root.selectGame(games[root.menuIndex].id)
  }

  function resetGames() {
    for (var i = 0; i < gameLoaders.count; i++) {
      var loader = gameLoaders.itemAt(i)
      if (loader) loader.resetGame()
    }
  }

  function currentLoader() {
    for (var i = 0; i < gameLoaders.count; i++) {
      var loader = gameLoaders.itemAt(i)
      if (loader && loader.metadata.id === root.selectedGame) return loader
    }
    return null
  }

  function finishRun(loader, primary, secondary) {
    if (!loader || !loader.item) return
    var result = scoreStore.record(loader.metadata.id, primary, secondary)
    if (result.storageFailed === true) root.storageWarning = true
    loader.item.setRecordResult(result)
  }

  Core.GameScores {
    id: scoreStore
  }

  OverlayWindow {
    id: panel
    shown: root.opened
    WlrLayershell.namespace: "omarcade"

    Rectangle {
      anchors.fill: parent
      color: Commons.Color.menu.scrim
    }

    MouseArea {
      anchors.fill: parent
      onClicked: root.dismiss()
    }

    Rectangle {
      id: card
      width: Math.min(Style.space(410), panel.width - Style.gapsOut * 2)
      height: Math.min(Style.space(650), panel.height - Style.gapsOut * 2)
      anchors.centerIn: parent
      color: Commons.Color.menu.background
      border.color: Commons.Color.menu.border
      border.width: Math.max(1, Style.space(1))
      radius: Style.cornerRadius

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
            root.goBack()
            event.accepted = true
            return
          }
          if (event.key === Qt.Key_R && !event.isAutoRepeat) {
            root.toggleRecords()
            event.accepted = true
            return
          }
          if (root.view === "records") return

          if (root.selectedGame === "menu") {
            if (event.key === Qt.Key_Up || event.key === Qt.Key_Left) {
              root.moveMenu(-1)
              event.accepted = true
            } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Right) {
              root.moveMenu(1)
              event.accepted = true
            } else if ((event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !event.isAutoRepeat) {
              root.chooseHighlighted()
              event.accepted = true
            }
            return
          }

          var loader = root.currentLoader()
          if (loader) loader.handleKey(event)
        }
      }

      Item {
        id: menuView
        anchors.fill: parent
        visible: root.view === "game" && root.selectedGame === "menu"

        Text {
          x: Style.space(22)
          y: Style.space(28)
          textFormat: Text.PlainText
          text: strings.t("menu.title")
          color: Commons.Color.menu.text
          font.family: Style.font.menuFamily
          font.pixelSize: Style.font.title
          font.bold: true
          font.letterSpacing: 1.2
        }
        Text {
          x: Style.space(22)
          y: Style.space(59)
          textFormat: Text.PlainText
          text: strings.t("menu.subtitle")
          color: Qt.alpha(Commons.Color.menu.text, 0.5)
          font.family: Style.font.menuFamily
          font.pixelSize: Style.font.body
        }

        ListView {
          id: menuList
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.leftMargin: Style.space(22)
          anchors.rightMargin: Style.space(22)
          anchors.top: parent.top
          anchors.topMargin: Style.space(108)
          anchors.bottom: parent.bottom
          anchors.bottomMargin: Style.space(52)
          clip: true
          spacing: Style.space(12)
          model: Registry.games()
          interactive: contentHeight > height

          delegate: Core.GameChoice {
            width: menuList.width
            height: Style.space(112)
            game: modelData
            selected: index === root.menuIndex
            primaryPr: scoreStore.boardFor(modelData.id).heightPr
            onHovered: root.menuIndex = index
            onChosen: root.selectGame(modelData.id)
          }
        }

        Text {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          anchors.bottomMargin: Style.space(20)
          textFormat: Text.PlainText
          horizontalAlignment: Text.AlignHCenter
          text: strings.t("menu.controls")
          color: Qt.alpha(Commons.Color.menu.text, 0.4)
          font.family: Style.font.menuFamily
          font.pixelSize: Style.font.caption
        }
      }

      Item {
        id: gameLayer
        anchors.fill: parent

        Repeater {
          id: gameLoaders
          model: Registry.games()

          delegate: Loader {
            id: loader
            property var metadata: modelData
            anchors.fill: gameLayer
            active: root.opened
            visible: root.view === "game" && root.selectedGame === metadata.id
            source: Qt.resolvedUrl(metadata.component)

            function resetGame() {
              if (loader.item) loader.item.reset()
            }
            function handleKey(event) {
              if (loader.item) loader.item.handleKey(event)
            }

            onLoaded: {
              loader.item.active = Qt.binding(function() { return root.opened && loader.visible })
              loader.item.board = Qt.binding(function() { return scoreStore.boardFor(loader.metadata.id) })
              loader.item.storageUnavailable = Qt.binding(function() {
                return root.storageWarning || scoreStore.unreadable || scoreStore.saveFailed
              })
              loader.item.recordsRequested.connect(root.toggleRecords)
              loader.item.runFinished.connect(function(primary, secondary) {
                root.finishRun(loader, primary, secondary)
              })
              loader.item.reset()
            }
          }
        }
      }

      Core.RecordView {
        anchors.fill: parent
        visible: root.view === "records"
        game: root.currentMetadata()
        board: root.currentBoard()
        storageUnavailable: root.storageWarning || scoreStore.unreadable || scoreStore.saveFailed
        onBackRequested: root.toggleRecords()
      }
    }
  }
}
