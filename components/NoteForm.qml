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
  property string selectedColor: ""
  property bool isTodo: false

  signal addRequested(string text, string label, string color, bool isTodo)

  function resetForm() {
    inputField.text = ""
    labelField.text = ""
    root.isTodo = false
  }

  function focusInput() {
    inputField.forceActiveFocus()
  }

  TextField {
    id: inputField
    width: parent.width
    placeholderText: "New sticky note…"
    onAccepted: {
      if (text.trim().length > 0) {
        root.addRequested(text.trim(), labelField.text.trim(), root.selectedColor, root.isTodo)
        resetForm()
      }
    }
  }

  TextField {
    id: labelField
    width: parent.width
    placeholderText: "Label (optional)"
    onAccepted: {
      if (inputField.text.trim().length > 0) {
        root.addRequested(inputField.text.trim(), labelField.text.trim(), root.selectedColor, root.isTodo)
        resetForm()
      }
    }
  }

  RowLayout {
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
      border.width: 1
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
    width: parent.width
    spacing: Style.space(6)

    CheckBox {
      id: newTodoCheck
      checked: root.isTodo
      onCheckedChanged: root.isTodo = checked
    }

    Text {
      text: "To-do"
      font.pixelSize: Style.font.caption
      color: root.barForeground
    }

    Item { Layout.fillWidth: true }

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
