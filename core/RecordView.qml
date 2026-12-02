import QtQuick
import qs.Commons
import qs.Commons as Commons
import "ScoreModel.js" as ScoreModel

Item {
  id: root

  property var game: null
  property var board: ScoreModel.emptyScores()
  property bool storageUnavailable: false
  readonly property color foreground: Commons.Color.menu.text
  readonly property color border: Commons.Color.menu.border
  readonly property color accent: Commons.Color.accent
  readonly property string fontFamily: Style.font.menuFamily

  signal backRequested()

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("../i18n")
  }

  function formatDate(value) {
    var date = new Date(value)
    return date.toLocaleDateString(Qt.locale(Commons.I18n.formatLocale), Locale.ShortFormat)
  }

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
    text: strings.t("game.recordsBack")
    color: root.accent
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
    font.bold: true

    MouseArea {
      anchors.fill: parent
      anchors.margins: -Style.space(10)
      cursorShape: Qt.PointingHandCursor
      onClicked: root.backRequested()
    }
  }

  Rectangle {
    id: primaryCard
    x: Style.space(22)
    y: Style.space(70)
    width: (parent.width - Style.space(54)) / 2
    height: Style.space(88)
    color: Qt.alpha(root.foreground, 0.035)
    border.color: Qt.alpha(root.border, 0.55)
    border.width: 1
    radius: Math.min(Style.cornerRadius, Style.space(10))

    Column {
      anchors.centerIn: parent
      spacing: Style.space(5)
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        textFormat: Text.PlainText
        text: root.game ? strings.t(root.game.primaryPrKey) : ""
        color: Qt.alpha(root.foreground, 0.55)
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        textFormat: Text.PlainText
        text: root.board.heightPr > 0 ? Commons.I18n.formatNumber(root.board.heightPr) : strings.t("game.emptyPr")
        color: root.accent
        font.family: root.fontFamily
        font.pixelSize: Style.font.heading
        font.bold: true
      }
    }
  }

  Rectangle {
    id: secondaryCard
    x: primaryCard.x + primaryCard.width + Style.space(10)
    y: primaryCard.y
    width: primaryCard.width
    height: primaryCard.height
    color: primaryCard.color
    border.color: primaryCard.border.color
    border.width: 1
    radius: primaryCard.radius

    Column {
      anchors.centerIn: parent
      spacing: Style.space(5)
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        textFormat: Text.PlainText
        text: root.game ? strings.t(root.game.secondaryPrKey) : ""
        color: Qt.alpha(root.foreground, 0.55)
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        textFormat: Text.PlainText
        text: root.board.streakPr > 0 ? Commons.I18n.formatNumber(root.board.streakPr) : strings.t("game.emptyPr")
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
    model: root.board.runs
    interactive: contentHeight > height

    delegate: Rectangle {
      width: runsList.width
      height: Style.space(38)
      color: index % 2 === 0 ? Qt.alpha(root.foreground, 0.025) : "transparent"
      radius: Math.min(Style.cornerRadius, Style.space(5))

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
        text: root.game ? strings.tn(root.game.primaryRunKey, modelData.height).arg(Commons.I18n.formatNumber(modelData.height)) : ""
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.body
        font.bold: index === 0
      }
      Text {
        x: Style.space(150)
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.game ? strings.tn(root.game.secondaryRunKey, modelData.bestStreak).arg(Commons.I18n.formatNumber(modelData.bestStreak)) : ""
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
    visible: root.board.runs.length === 0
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
    anchors.bottomMargin: Style.space(43)
    anchors.leftMargin: Style.space(22)
    anchors.rightMargin: Style.space(22)
    visible: root.storageUnavailable
    textFormat: Text.PlainText
    horizontalAlignment: Text.AlignHCenter
    wrapMode: Text.WordWrap
    text: strings.t("game.storageError")
    color: Commons.Color.urgent
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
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
