import QtQuick
import qs.Commons

Row {
  id: root
  width: parent.width
  spacing: Style.space(4)

  property color barForeground: "#ffffff"
  property var availableLabels: []
  property string activeLabel: ""

  signal filterChanged(string label)

  visible: availableLabels && availableLabels.length > 0

  Rectangle {
    id: allChip
    height: 22
    width: allLabel.implicitWidth + Style.space(12)
    radius: 11
    color: root.activeLabel === "" ? "#333333" : "transparent"
    border.width: root.activeLabel === "" ? 0 : 1
    border.color: root.barForeground

    Text {
      id: allLabel
      anchors.centerIn: parent
      text: "All"
      font.pixelSize: Style.font.caption
      color: root.activeLabel === "" ? "#ffffff" : root.barForeground
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: root.filterChanged("")
    }
  }

  Repeater {
    model: root.availableLabels
    delegate: Rectangle {
      height: 22
      width: labelChipText.implicitWidth + Style.space(12)
      radius: 11
      color: root.activeLabel === modelData ? "#333333" : "transparent"
      border.width: root.activeLabel === modelData ? 0 : 1
      border.color: root.barForeground

      Text {
        id: labelChipText
        anchors.centerIn: parent
        text: modelData
        font.pixelSize: Style.font.caption
        color: root.activeLabel === modelData ? "#ffffff" : root.barForeground
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.filterChanged(modelData)
      }
    }
  }
}
