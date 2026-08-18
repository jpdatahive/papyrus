import QtQuick
import QtQuick.Layouts
import qs.Commons

Column {
  id: root
  width: parent.width
  spacing: Style.space(8)

  property color barForeground: "#ffffff"
  property string activeTab: "notes" // "notes" | "settings"
  signal tabSelected(string tab)

  RowLayout {
    width: parent.width
    spacing: Style.space(6)

    Text {
      text: "Papyrus"
      font.bold: true
      font.pixelSize: Style.font.subtitle
      color: root.barForeground
    }

    Item { Layout.fillWidth: true }
  }

  Row {
    width: parent.width
    spacing: Style.space(4)

    Rectangle {
      width: (parent.width - Style.space(4)) / 2
      height: 32
      radius: Style.space(4)
      color: root.activeTab === "notes" ? "#333333" : "transparent"
      border.width: 1
      border.color: root.barForeground

      Text {
        anchors.centerIn: parent
        text: "Notes"
        color: root.activeTab === "notes" ? "#ffffff" : root.barForeground
        font.pixelSize: Style.font.caption
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.tabSelected("notes")
      }
    }

    Rectangle {
      width: (parent.width - Style.space(4)) / 2
      height: 32
      radius: Style.space(4)
      color: root.activeTab === "settings" ? "#333333" : "transparent"
      border.width: 1
      border.color: root.barForeground

      Text {
        anchors.centerIn: parent
        text: "Settings"
        color: root.activeTab === "settings" ? "#ffffff" : root.barForeground
        font.pixelSize: Style.font.caption
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.tabSelected("settings")
      }
    }
  }
}
