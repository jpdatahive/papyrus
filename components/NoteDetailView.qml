import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons
import "../Model.js" as Model

Column {
  id: root
  width: parent.width
  spacing: Style.space(8)

  property color barForeground: "#ffffff"
  property var stickyColors: []
  property var notesModel: null
  property int openNoteIndex: -1

  readonly property string draftText: detailTextArea.text
  readonly property string draftLabel: detailLabelField.text
  property string draftColor: ""
  property bool draftIsTodo: false
  property bool draftDone: false
  property bool draftPinned: false
  readonly property bool isFocused: detailTextArea.activeFocus || detailLabelField.activeFocus

  signal backRequested()
  signal deleteRequested()
  signal moveRequested(int direction)

  function loadNote(item) {
    if (!item) return
    detailTextArea.text = item.text || ""
    detailLabelField.text = item.label || ""
    draftColor = item.color || ""
    draftIsTodo = !!item.isTodo
    draftDone = !!item.done
    draftPinned = !!item.pinned
  }

  Keys.onEscapePressed: function(event) {
    root.backRequested()
    event.accepted = true
  }

  RowLayout {
    width: parent.width
    spacing: Style.space(6)

    Text {
      text: "‹ Back"
      color: root.barForeground
      font.pixelSize: Style.font.caption
      font.underline: true

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.backRequested()
      }
    }

    Item { Layout.fillWidth: true }

    Row {
      spacing: Style.space(8)
      visible: root.notesModel ? root.notesModel.count > 1 : false

      Text {
        id: detailMovePrev
        text: "‹ Move earlier"
        color: root.barForeground
        font.pixelSize: Style.font.caption
        font.underline: true
        readonly property bool canMove: Model.canMove(root.notesModel, root.openNoteIndex, -1, "")
        opacity: canMove ? (detailMovePrevMouse.containsMouse ? 1.0 : 0.75) : 0.3
        enabled: canMove

        MouseArea {
          id: detailMovePrevMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: detailMovePrev.canMove ? Qt.PointingHandCursor : Qt.ArrowCursor
          onClicked: if (detailMovePrev.canMove) root.moveRequested(-1)
        }
      }

      Text {
        text: "•"
        color: root.barForeground
        font.pixelSize: Style.font.caption
        opacity: 0.5
      }

      Text {
        id: detailMoveNext
        text: "Move later ›"
        color: root.barForeground
        font.pixelSize: Style.font.caption
        font.underline: true
        readonly property bool canMove: Model.canMove(root.notesModel, root.openNoteIndex, 1, "")
        opacity: canMove ? (detailMoveNextMouse.containsMouse ? 1.0 : 0.75) : 0.3
        enabled: canMove

        MouseArea {
          id: detailMoveNextMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: detailMoveNext.canMove ? Qt.PointingHandCursor : Qt.ArrowCursor
          onClicked: if (detailMoveNext.canMove) root.moveRequested(1)
        }
      }
    }

    Item { Layout.fillWidth: true }

    Text {
      text: "Delete"
      color: root.barForeground
      font.pixelSize: Style.font.caption
      font.underline: true

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.deleteRequested()
      }
    }
  }

  RowLayout {
    width: parent.width
    spacing: Style.space(6)
    visible: root.draftIsTodo

    CheckBox {
      id: doneCheckBox
      checked: root.draftDone
      onToggled: root.draftDone = checked
    }

    Text {
      text: "Done"
      font.pixelSize: Style.font.caption
      color: root.barForeground
    }
  }

  ScrollView {
    width: parent.width
    height: Style.space(200)
    clip: true

    TextArea {
      id: detailTextArea
      width: parent.width
      wrapMode: TextArea.Wrap
      font.pixelSize: Style.font.body
    }
  }

  TextField {
    id: detailLabelField
    width: parent.width
    placeholderText: "Label (optional)"
  }

  RowLayout {
    width: parent.width
    spacing: Style.space(6)

    Repeater {
      model: root.stickyColors
      delegate: Rectangle {
        width: 18
        height: 18
        radius: 9
        color: modelData
        border.width: root.draftColor === modelData ? 2 : 0
        border.color: root.barForeground

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: root.draftColor = modelData
        }
      }
    }

    Rectangle {
      width: 18
      height: 18
      radius: 9
      color: "transparent"
      border.width: root.draftColor === "" ? 2 : 1
      border.color: root.barForeground

      Text {
        anchors.centerIn: parent
        text: "×"
        font.pixelSize: 10
        color: root.barForeground
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.draftColor = ""
      }
    }

    Item { Layout.fillWidth: true }

    CheckBox {
      id: pinnedCheckBox
      checked: root.draftPinned
      onToggled: root.draftPinned = checked
    }

    Text {
      text: "Pinned"
      font.pixelSize: Style.font.caption
      color: root.barForeground
    }

    CheckBox {
      id: todoCheckBox
      checked: root.draftIsTodo
      onToggled: root.draftIsTodo = checked
    }

    Text {
      text: "To-do"
      font.pixelSize: Style.font.caption
      color: root.barForeground
    }
  }
}
