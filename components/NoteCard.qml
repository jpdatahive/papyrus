import QtQuick
import QtQuick.Layouts
import qs.Commons
import "../Model.js" as Model

Rectangle {
  id: root

  property color barForeground: "#ffffff"
  property string layoutMode: "grid" // "grid" | "list"
  property bool rotationEnabled: true
  property string activeLabelFilter: ""
  property string searchQuery: ""
  property var notesModel: null
  property int itemIndex: -1

  property string noteText: ""
  property string noteColor: ""
  property string noteLabel: ""
  property bool noteIsTodo: false
  property bool noteDone: false
  property bool notePinned: false

  signal openRequested(int index)
  signal toggleDoneRequested(int index)
  signal togglePinRequested(int index)
  signal moveRequested(int index, int direction)
  signal removeRequested(int index)

  readonly property bool hasColor: noteColor && noteColor.length > 0
  readonly property color noteTextColor: hasColor ? "#333333" : barForeground
  readonly property bool matchesFilter: Model.matchesFilterAndSearch({ text: noteText, label: noteLabel }, activeLabelFilter, searchQuery)

  visible: matchesFilter
  Layout.preferredWidth: matchesFilter
    ? (layoutMode === "grid" ? (parent.width - Style.space(8)) / 2 : parent.width)
    : 0
  Layout.preferredHeight: matchesFilter
    ? (layoutMode === "grid" ? Style.space(100) : Style.space(76))
    : 0
  Layout.fillWidth: layoutMode === "list" && matchesFilter
  radius: 4
  color: hasColor ? noteColor : "transparent"
  border.width: hasColor ? 0 : 1
  border.color: barForeground
  rotation: rotationEnabled ? (itemIndex % 2 === 0 ? -2 : 2) : 0

  Behavior on rotation {
    NumberAnimation { duration: 150 }
  }

  // Corpo do card — clique abre a nota
  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.openRequested(root.itemIndex)
  }

  Column {
    anchors.fill: parent
    anchors.margins: Style.space(8)
    anchors.topMargin: Style.space(22)
    spacing: Style.space(4)

    Rectangle {
      visible: root.noteLabel && root.noteLabel.length > 0
      width: labelText.implicitWidth + Style.space(8)
      height: labelText.implicitHeight + Style.space(2)
      radius: 8
      color: root.noteTextColor

      Text {
        id: labelText
        anchors.centerIn: parent
        text: root.noteLabel
        color: root.hasColor ? root.noteColor : "#ffffff"
        font.pixelSize: Style.font.caption
      }
    }

    Text {
      width: parent.width
      text: root.noteText
      wrapMode: Text.WordWrap
      maximumLineCount: root.layoutMode === "grid" ? 3 : 2
      elide: Text.ElideRight
      color: root.noteTextColor
      font.pixelSize: Style.font.body
      font.strikeout: root.noteIsTodo && root.noteDone
      opacity: root.noteIsTodo && root.noteDone ? 0.5 : 1.0
    }
  }

  // Checkbox de to-do — canto esquerdo
  Rectangle {
    visible: root.noteIsTodo
    width: Style.space(14)
    height: Style.space(14)
    radius: Style.space(3)
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.margins: Style.space(4)
    color: root.noteDone ? "#333333" : "transparent"
    border.width: root.noteDone ? 0 : 1.5
    border.color: root.noteTextColor

    Text {
      anchors.centerIn: parent
      visible: root.noteDone
      text: "\uf00c"
      font.pixelSize: Style.font.caption
      color: "#ffffff"
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: root.toggleDoneRequested(root.itemIndex)
    }
  }

  // Botões de ação no canto direito: Fixar, Mover Anterior, Mover Próximo, Remover
  Row {
    anchors.top: parent.top
    anchors.right: parent.right
    anchors.margins: Style.space(4)
    spacing: Style.space(3)

    // Fixar / Desafixar
    Rectangle {
      id: pinBtn
      width: Style.space(16)
      height: Style.space(16)
      radius: Style.space(8)
      opacity: root.notePinned ? 1.0 : (pinMouse.containsMouse ? 0.75 : 0.25)
      color: (pinMouse.containsMouse || root.notePinned) ? "#0000004d" : "#00000026"

      Text {
        anchors.centerIn: parent
        text: "\uf08d"
        font.pixelSize: Style.font.caption
        color: root.noteTextColor
      }

      MouseArea {
        id: pinMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.togglePinRequested(root.itemIndex)
      }
    }

    // Mover para trás / cima
    Rectangle {
      id: movePrevBtn
      width: Style.space(16)
      height: Style.space(16)
      radius: Style.space(8)
      readonly property bool canMove: Model.canMove(root.notesModel, root.itemIndex, -1, root.activeLabelFilter, root.searchQuery)
      visible: root.notesModel ? root.notesModel.count > 1 : false
      opacity: canMove ? (movePrevMouse.containsMouse ? 1.0 : 0.75) : 0.25
      color: movePrevMouse.containsMouse && canMove ? "#0000004d" : "#00000026"

      Text {
        anchors.centerIn: parent
        text: root.layoutMode === "grid" ? "‹" : "▲"
        font.pixelSize: Style.font.caption
        font.bold: true
        color: root.noteTextColor
      }

      MouseArea {
        id: movePrevMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: movePrevBtn.canMove ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
          if (movePrevBtn.canMove) root.moveRequested(root.itemIndex, -1)
        }
      }
    }

    // Mover para frente / baixo
    Rectangle {
      id: moveNextBtn
      width: Style.space(16)
      height: Style.space(16)
      radius: Style.space(8)
      readonly property bool canMove: Model.canMove(root.notesModel, root.itemIndex, 1, root.activeLabelFilter, root.searchQuery)
      visible: root.notesModel ? root.notesModel.count > 1 : false
      opacity: canMove ? (moveNextMouse.containsMouse ? 1.0 : 0.75) : 0.25
      color: moveNextMouse.containsMouse && canMove ? "#0000004d" : "#00000026"

      Text {
        anchors.centerIn: parent
        text: root.layoutMode === "grid" ? "›" : "▼"
        font.pixelSize: Style.font.caption
        font.bold: true
        color: root.noteTextColor
      }

      MouseArea {
        id: moveNextMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: moveNextBtn.canMove ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
          if (moveNextBtn.canMove) root.moveRequested(root.itemIndex, 1)
        }
      }
    }

    // "x" de remoção
    Rectangle {
      id: removeBtn
      width: Style.space(16)
      height: Style.space(16)
      radius: Style.space(8)
      color: removeMouse.containsMouse ? "#0000004d" : "#00000026"

      Text {
        anchors.centerIn: parent
        text: "×"
        font.pixelSize: Style.font.bodySmall
        color: root.noteTextColor
      }

      MouseArea {
        id: removeMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.removeRequested(root.itemIndex)
      }
    }
  }
}
