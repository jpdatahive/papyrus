import QtQuick
import QtQuick.Layouts
import qs.Commons

Column {
  id: root
  width: parent.width
  spacing: Style.space(8)

  property color barForeground: "#ffffff"
  property string activeTab: "notes" // "notes" | "settings"
  property var todoStats: ({ total: 0, done: 0, pending: 0 })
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

    Rectangle {
      visible: !!root.todoStats && root.todoStats.total > 0
      height: Style.space(20)
      radius: Style.space(10)
      color: (root.todoStats && root.todoStats.done === root.todoStats.total) ? "#0000004d" : "#00000026"
      border.width: 1
      border.color: (root.todoStats && root.todoStats.done === root.todoStats.total) ? root.barForeground : Util.alpha(root.barForeground, 0.4)
      implicitWidth: badgeRow.implicitWidth + Style.space(12)

      Row {
        id: badgeRow
        anchors.centerIn: parent
        spacing: Style.space(4)

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: "\uf00c"
          font.pixelSize: Style.font.caption
          color: root.barForeground
          opacity: (root.todoStats && root.todoStats.done === root.todoStats.total) ? 1.0 : 0.6
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: root.todoStats ? (root.todoStats.done + "/" + root.todoStats.total) : ""
          font.pixelSize: Style.font.caption
          font.bold: true
          color: root.barForeground
        }
      }
    }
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
