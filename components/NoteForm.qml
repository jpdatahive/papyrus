import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons

Column {
  id: root
  width: parent.width
  spacing: Style.space(6)

  property color barForeground: "#ffffff"
  property var stickyColors: []
  property string defaultColor: ""
  property string selectedColor: defaultColor
  property bool isTodo: false
  property bool expanded: false
  readonly property bool isFocused: root.expanded && (inputField.activeFocus || labelField.activeFocus)

  signal addRequested(string text, string label, string color, bool isTodo)

  function resetForm() {
    inputField.text = ""
    labelField.text = ""
    root.isTodo = false
    root.selectedColor = root.defaultColor
  }

  function focusInput() {
    inputField.forceActiveFocus()
  }

  // --- Barra quando recolhido ---
  Rectangle {
    id: collapsedBar
    visible: !root.expanded
    width: parent.width
    height: 32
    implicitHeight: 32
    radius: 4
    color: collapsedMouse.containsMouse ? "#0000004d" : "transparent"
    border.width: 1
    border.color: collapsedMouse.containsMouse ? root.barForeground : "#444444"

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: Style.space(8)
      anchors.rightMargin: Style.space(8)
      spacing: Style.space(6)

      Text {
        text: "+"
        font.pixelSize: Style.font.body
        font.bold: true
        color: root.barForeground
      }

      Text {
        Layout.fillWidth: true
        text: "New note…"
        font.pixelSize: Style.font.body
        color: root.barForeground
        opacity: collapsedMouse.containsMouse ? 1.0 : 0.6
      }

      Text {
        text: "▼"
        font.pixelSize: Style.font.caption
        color: root.barForeground
        opacity: 0.5
      }
    }

    MouseArea {
      id: collapsedMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: {
        root.expanded = true
        Qt.callLater(function() { root.focusInput() })
      }
    }
  }

  // --- Cabeçalho quando expandido ---
  RowLayout {
    visible: root.expanded
    width: parent.width
    spacing: Style.space(6)

    Text {
      text: "New note"
      font.bold: true
      font.pixelSize: Style.font.caption
      color: root.barForeground
      opacity: 0.8
    }

    Item { Layout.fillWidth: true }

    Text {
      text: "Collapse ▲"
      font.pixelSize: Style.font.caption
      color: root.barForeground
      font.underline: true
      opacity: collapseBtnMouse.containsMouse ? 1.0 : 0.6

      MouseArea {
        id: collapseBtnMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          root.expanded = false
        }
      }
    }
  }

  TextField {
    id: inputField
    visible: root.expanded
    width: parent.width
    placeholderText: "New sticky note…"
    onAccepted: {
      if (text.trim().length > 0) {
        root.addRequested(text.trim(), labelField.text.trim(), root.selectedColor, root.isTodo)
        resetForm()
      }
    }
    Keys.onEscapePressed: function(event) {
      if (text.length === 0 && labelField.text.length === 0) {
        root.expanded = false
        event.accepted = true
      }
    }
  }

  TextField {
    id: labelField
    visible: root.expanded
    width: parent.width
    placeholderText: "Label (optional)"
    onAccepted: {
      if (inputField.text.trim().length > 0) {
        root.addRequested(inputField.text.trim(), labelField.text.trim(), root.selectedColor, root.isTodo)
        resetForm()
      }
    }
    Keys.onEscapePressed: function(event) {
      if (text.length === 0 && inputField.text.length === 0) {
        root.expanded = false
        event.accepted = true
      }
    }
  }

  RowLayout {
    visible: root.expanded
    width: parent.width
    spacing: Style.space(6)

    Repeater {
      model: root.stickyColors
      delegate: Rectangle {
        width: 20
        height: 20
        radius: 10
        color: modelData
        border.width: root.selectedColor === modelData ? 2 : 0
        border.color: root.barForeground

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: root.selectedColor = modelData
        }
      }
    }

    Rectangle {
      width: 20
      height: 20
      radius: 10
      color: "transparent"
      border.width: root.selectedColor === "" ? 2 : 1
      border.color: root.barForeground

      Text {
        anchors.centerIn: parent
        text: "×"
        font.pixelSize: 11
        color: root.barForeground
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.selectedColor = ""
      }
    }

    Item { Layout.fillWidth: true }
  }

  RowLayout {
    visible: root.expanded
    width: parent.width
    spacing: Style.space(6)

    CheckBox {
      id: newTodoCheck
      checked: root.isTodo
      onToggled: root.isTodo = checked
    }

    Text {
      text: "To-do"
      font.pixelSize: Style.font.caption
      color: root.barForeground
    }

    Item { Layout.fillWidth: true }

    Button {
      text: "Cancel"
      onClicked: {
        root.resetForm()
        root.expanded = false
      }
    }

    Button {
      text: "Add"
      onClicked: {
        if (inputField.text.trim().length > 0) {
          root.addRequested(inputField.text.trim(), labelField.text.trim(), root.selectedColor, root.isTodo)
          resetForm()
        }
      }
    }
  }
}
