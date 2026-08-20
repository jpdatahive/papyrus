import QtQuick
import Quickshell
import qs.Ui

BarWidget {
  id: root
  moduleName: "sisyphus.papyrus"

  readonly property bool opened: panelLoader.item
    ? panelLoader.item.opened === true
    : false
  readonly property bool popoutSwitchClosing: panelLoader.item
    ? panelLoader.item.popoutSwitchClosing === true
    : false

  function open() { if (panelLoader.item) panelLoader.item.open() }
  function close() { if (panelLoader.item) panelLoader.item.close() }
  function toggle() { if (panelLoader.item) panelLoader.item.toggle() }
  function closeForPopoutSwitch() { if (panelLoader.item) panelLoader.item.closeForPopoutSwitch() }

  function injectPanel() {
    if (!panelLoader.item) return
    panelLoader.item.bar = root.bar
    panelLoader.item.anchorItem = button
    panelLoader.item.hostWidget = root
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  onBarChanged: injectPanel()

  Loader {
    id: panelLoader
    active: true
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: { root.injectPanel(); Qt.callLater(root.injectPanel) }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "\uf249 " + (panelLoader.item ? panelLoader.item.noteCount : 0)
    tooltipText: {
      if (!panelLoader.item) return "Open Papyrus"
      var count = panelLoader.item.noteCount
      var stats = panelLoader.item.todoStats
      if (stats && stats.total > 0) {
        return "Papyrus (" + count + " " + (count === 1 ? "note" : "notes") + ", " + stats.done + "/" + stats.total + " to-dos)"
      }
      return "Papyrus (" + count + " " + (count === 1 ? "note" : "notes") + ")"
    }
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.LeftButton) root.toggle()
    }
  }
}