import QtQuick
import qs.Commons
import qs.Commons as Commons

// Every game uses this shell. Games supply content and strings, not visual tokens.
Item {
  id: root

  property string title: ""
  property int score: 0
  property int primaryPr: 0
  property string secondaryText: ""
  property bool secondaryAccent: false
  property bool overlayVisible: false
  property string overlayTitle: ""
  property string overlayMessage: ""
  property string overlayHint: ""
  property bool overlayAccent: false
  property string controlsText: ""

  readonly property color background: Commons.Color.menu.background
  readonly property color foreground: Commons.Color.menu.text
  readonly property color border: Commons.Color.menu.border
  readonly property color accent: Commons.Color.accent
  readonly property string fontFamily: Style.font.menuFamily

  default property alias gameContent: contentHost.data

  signal recordsRequested()
  signal activated()

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("../i18n")
  }

  Text {
    id: titleText
    x: Style.space(22)
    y: Style.space(18)
    textFormat: Text.PlainText
    text: root.title
    color: root.foreground
    font.family: root.fontFamily
    font.pixelSize: Style.font.title
    font.bold: true
    font.letterSpacing: 1.4
  }

  Text {
    anchors.right: parent.right
    anchors.rightMargin: Style.space(22)
    anchors.verticalCenter: titleText.verticalCenter
    textFormat: Text.PlainText
    text: strings.t("game.pr").arg(Commons.I18n.formatNumber(root.primaryPr))
    color: root.accent
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
    font.bold: true

    MouseArea {
      anchors.fill: parent
      anchors.margins: -Style.space(10)
      cursorShape: Qt.PointingHandCursor
      onClicked: root.recordsRequested()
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
    text: root.secondaryText
    color: root.secondaryAccent ? root.accent : Qt.alpha(root.foreground, 0.5)
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
    font.bold: root.secondaryAccent
  }

  Item {
    id: contentHost
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.topMargin: Style.space(128)
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Style.space(56)

    MouseArea {
      anchors.fill: parent
      onClicked: root.activated()
    }

    Rectangle {
      width: parent.width - Style.space(42)
      height: Style.space(136)
      anchors.centerIn: parent
      visible: root.overlayVisible
      z: 1
      color: Qt.alpha(root.background, 0.94)
      border.color: Qt.alpha(root.border, 0.65)
      border.width: 1
      radius: Math.min(Style.cornerRadius, Style.space(12))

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
          text: root.overlayTitle
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.heading
          font.bold: true
          wrapMode: Text.WordWrap
        }
        Text {
          width: parent.width
          textFormat: Text.PlainText
          horizontalAlignment: Text.AlignHCenter
          text: root.overlayMessage
          color: root.overlayAccent ? root.accent : Qt.alpha(root.foreground, 0.65)
          font.family: root.fontFamily
          font.pixelSize: Style.font.body
          wrapMode: Text.WordWrap
        }
        Text {
          width: parent.width
          textFormat: Text.PlainText
          horizontalAlignment: Text.AlignHCenter
          text: root.overlayHint
          color: Qt.alpha(root.foreground, 0.45)
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          font.bold: true
          wrapMode: Text.WordWrap
        }
      }

      MouseArea {
        anchors.fill: parent
        onClicked: root.activated()
      }
    }
  }

  Text {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Style.space(20)
    textFormat: Text.PlainText
    horizontalAlignment: Text.AlignHCenter
    text: root.controlsText
    color: Qt.alpha(root.foreground, 0.4)
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
  }
}
