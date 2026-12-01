import QtQuick
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "io.github.iampoul.omastack"

  readonly property string pluginId: "io.github.iampoul.omastack"

  function summonOverlay() {
    if (root.bar && root.bar.shell) {
      if (typeof root.bar.shell.summon === "function") {
        root.bar.shell.summon(root.pluginId)
        return
      }
      if (typeof root.bar.shell.toggle === "function") {
        root.bar.shell.toggle(root.pluginId)
        return
      }
    }
    if (root.bar && typeof root.bar.run === "function")
      root.bar.run("omarchy-shell shell summon " + root.pluginId)
  }

  implicitWidth: Style.space(32)
  implicitHeight: root.barSize

  WidgetButton {
    id: button
    anchors.fill: parent
    text: ""
    bar: root.bar
    horizontalMargin: 0
    verticalPadding: 0
    fixedWidth: root.implicitWidth
    fixedHeight: root.implicitHeight
    onPressed: root.summonOverlay()

    Item {
      width: 20
      height: 18
      anchors.centerIn: parent

      Rectangle {
        width: 12
        height: 4
        anchors.horizontalCenter: parent.horizontalCenter
        y: 1
        radius: Math.min(1, Style.cornerRadius)
        color: Color.accent
      }
      Rectangle {
        width: 16
        height: 4
        anchors.horizontalCenter: parent.horizontalCenter
        y: 7
        radius: Math.min(1, Style.cornerRadius)
        color: root.bar ? root.bar.foreground : "#a6adc8"
        opacity: 0.8
      }
      Rectangle {
        width: 10
        height: 4
        anchors.horizontalCenter: parent.horizontalCenter
        y: 13
        radius: Math.min(1, Style.cornerRadius)
        color: root.bar ? root.bar.foreground : "#a6adc8"
        opacity: 0.45
      }
    }
  }
}
