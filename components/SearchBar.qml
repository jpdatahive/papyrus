import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons

Rectangle {
  id: root
  width: parent.width
  height: 32
  implicitHeight: 32
  radius: 4
  color: "transparent"
  border.width: 1
  border.color: searchInput.activeFocus ? root.barForeground : "#444444"

  property color barForeground: "#ffffff"
  property alias text: searchInput.text
  readonly property bool isFocused: searchInput.activeFocus

  signal searchChanged(string query)

  function clear() {
    searchInput.text = ""
    root.searchChanged("")
  }

  function focusInput() {
    searchInput.forceActiveFocus()
  }

  RowLayout {
    anchors.fill: parent
    anchors.leftMargin: Style.space(8)
    anchors.rightMargin: Style.space(6)
    spacing: Style.space(6)

    Text {
      text: "\uf002"
      font.pixelSize: Style.font.caption
      opacity: 0.7
      color: root.barForeground
    }

    TextInput {
      id: searchInput
      Layout.fillWidth: true
      font.pixelSize: Style.font.body
      color: root.barForeground
      selectionColor: "#555555"
      selectedTextColor: "#ffffff"
      clip: true

      Keys.onEscapePressed: function(event) {
        if (searchInput.text.length > 0) {
          root.clear()
          event.accepted = true
        }
      }

      Text {
        anchors.fill: parent
        text: "Search notes…"
        font.pixelSize: Style.font.body
        color: root.barForeground
        opacity: 0.4
        visible: !searchInput.text && !searchInput.activeFocus
      }

      onTextChanged: root.searchChanged(text)
    }

    Rectangle {
      id: clearBtn
      visible: searchInput.text.length > 0
      width: Style.space(18)
      height: Style.space(18)
      radius: Style.space(9)
      color: clearMouse.containsMouse ? "#0000004d" : "transparent"

      Text {
        anchors.centerIn: parent
        text: "×"
        font.pixelSize: Style.font.bodySmall
        color: root.barForeground
      }

      MouseArea {
        id: clearMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clear()
      }
    }
  }
}
