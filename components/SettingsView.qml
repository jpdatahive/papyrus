import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons

Column {
  id: root
  width: parent.width
  spacing: Style.space(14)

  property color barForeground: "#ffffff"
  property var stickyColors: []
  property bool rotationEnabled: true
  property string defaultColor: ""
  property string layoutMode: "grid" // "grid" | "list"

  signal rotationToggled(bool enabled)
  signal defaultColorSelected(string color)
  signal layoutModeSelected(string mode)

  Column {
    width: parent.width
    spacing: Style.space(6)

    Text {
      text: "Tilt"
      font.pixelSize: Style.font.caption
      color: root.barForeground
    }

    RowLayout {
      spacing: Style.space(6)

      CheckBox {
        id: rotationToggle
        checked: root.rotationEnabled
        onCheckedChanged: root.rotationToggled(checked)
      }

      Text {
        text: "Enable slight rotation"
        font.pixelSize: Style.font.caption
        color: root.barForeground
      }
    }
  }

  Column {
    width: parent.width
    spacing: Style.space(6)

    Text {
      text: "Default note color"
      font.pixelSize: Style.font.caption
      color: root.barForeground
    }

    Row {
      spacing: Style.space(6)

      Repeater {
        model: root.stickyColors
        delegate: Rectangle {
          width: 22
          height: 22
          radius: 11
          color: modelData
          border.width: root.defaultColor === modelData ? 2 : 0
          border.color: root.barForeground

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.defaultColorSelected(modelData)
          }
        }
      }

      Rectangle {
        width: 22
        height: 22
        radius: 11
        color: "transparent"
        border.width: root.defaultColor === "" ? 2 : 1
        border.color: root.barForeground

        Text {
          anchors.centerIn: parent
          text: "×"
          font.pixelSize: 12
          color: root.barForeground
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: root.defaultColorSelected("")
        }
      }
    }

    Text {
      width: parent.width
      text: "\"No color\" uses default appearance of Omarchy"
      wrapMode: Text.WordWrap
      font.pixelSize: Style.font.caption
      color: root.barForeground
      opacity: 0.7
    }
  }

  Column {
    width: parent.width
    spacing: Style.space(6)

    Text {
      text: "Layout"
      font.pixelSize: Style.font.caption
      color: root.barForeground
    }

    Row {
      width: parent.width
      spacing: Style.space(4)

      Rectangle {
        width: (parent.width - Style.space(4)) / 2
        height: 32
        radius: Style.space(4)
        color: root.layoutMode === "grid" ? "#333333" : "transparent"
        border.width: 1
        border.color: root.barForeground

        Text {
          anchors.centerIn: parent
          text: "Grid"
          color: root.layoutMode === "grid" ? "#ffffff" : root.barForeground
          font.pixelSize: Style.font.caption
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: root.layoutModeSelected("grid")
        }
      }

      Rectangle {
        width: (parent.width - Style.space(4)) / 2
        height: 32
        radius: Style.space(4)
        color: root.layoutMode === "list" ? "#333333" : "transparent"
        border.width: 1
        border.color: root.barForeground

        Text {
          anchors.centerIn: parent
          text: "List"
          color: root.layoutMode === "list" ? "#ffffff" : root.barForeground
          font.pixelSize: Style.font.caption
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: root.layoutModeSelected("list")
        }
      }
    }
  }
}
