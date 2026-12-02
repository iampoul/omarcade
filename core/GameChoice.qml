import QtQuick
import qs.Commons
import qs.Commons as Commons

Rectangle {
  id: root

  property var game: null
  property bool selected: false
  property int primaryPr: 0
  readonly property color foreground: Commons.Color.menu.text
  readonly property color borderColorToken: Commons.Color.menu.border
  readonly property color accent: Commons.Color.accent

  signal chosen()
  signal hovered()

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("../i18n")
  }

  color: root.selected ? Qt.alpha(root.accent, 0.08) : Qt.alpha(root.foreground, 0.025)
  border.color: root.selected ? root.accent : Qt.alpha(root.borderColorToken, 0.65)
  border.width: 1
  radius: Math.min(Style.cornerRadius, Style.space(12))

  Text {
    x: Style.space(16)
    y: Style.space(13)
    textFormat: Text.PlainText
    text: root.game ? strings.t(root.game.titleKey) : ""
    color: root.selected ? root.accent : root.foreground
    font.family: Style.font.menuFamily
    font.pixelSize: Style.font.heading
    font.bold: true
    font.letterSpacing: 0.8
  }
  Text {
    x: Style.space(16)
    y: Style.space(40)
    width: parent.width - Style.space(32)
    textFormat: Text.PlainText
    text: root.game ? strings.t(root.game.descriptionKey) : ""
    color: Qt.alpha(root.foreground, 0.6)
    font.family: Style.font.menuFamily
    font.pixelSize: Style.font.body
    wrapMode: Text.WordWrap
  }
  Text {
    x: Style.space(16)
    y: Style.space(72)
    textFormat: Text.PlainText
    text: strings.t("game.pr").arg(Commons.I18n.formatNumber(root.primaryPr))
    color: root.foreground
    font.family: Style.font.menuFamily
    font.pixelSize: Style.font.title
    font.bold: true
  }
  Text {
    anchors.right: parent.right
    anchors.rightMargin: Style.space(16)
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Style.space(14)
    visible: root.selected
    textFormat: Text.PlainText
    text: strings.t("menu.play")
    color: Qt.alpha(root.foreground, 0.4)
    font.family: Style.font.menuFamily
    font.pixelSize: Style.font.caption
    font.bold: true
  }
  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    onEntered: root.hovered()
    onClicked: root.chosen()
  }
}
