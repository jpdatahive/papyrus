import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons

Flickable {
  id: root
  width: parent.width
  contentWidth: width
  contentHeight: notesGrid.implicitHeight
  clip: true
  boundsBehavior: Flickable.StopAtBounds
  flickableDirection: Flickable.VerticalFlick
  interactive: contentHeight > height

  ScrollBar.vertical: ScrollBar {
    policy: ScrollBar.AsNeeded
  }

  property var notesModel: null
  property color barForeground: "#ffffff"
  property string layoutMode: "grid" // "grid" | "list"
  property bool rotationEnabled: true
  property string activeLabelFilter: ""
  property string searchQuery: ""

  readonly property real gridImplicitHeight: notesGrid.implicitHeight

  signal openNote(int index)
  signal toggleDone(int index)
  signal togglePin(int index)
  signal moveNote(int index, int direction)
  signal removeNote(int index)

  function scrollBy(dy) {
    root.contentY = Math.max(0, Math.min(
      root.contentY + dy,
      Math.max(0, root.contentHeight - root.height)
    ))
  }

  GridLayout {
    id: notesGrid
    width: root.width - (root.contentHeight > root.height ? Style.space(8) : 0)
    height: implicitHeight
    columns: root.layoutMode === "grid" ? 2 : 1
    rowSpacing: Style.space(8)
    columnSpacing: Style.space(8)

    Repeater {
      model: root.notesModel
      delegate: NoteCard {
        barForeground: root.barForeground
        layoutMode: root.layoutMode
        rotationEnabled: root.rotationEnabled
        activeLabelFilter: root.activeLabelFilter
        searchQuery: root.searchQuery
        notesModel: root.notesModel
        itemIndex: index

        noteText: model.text || ""
        noteColor: model.color || ""
        noteLabel: model.label || ""
        noteIsTodo: !!model.isTodo
        noteDone: !!model.done
        notePinned: !!model.pinned

        onOpenRequested: function(idx) { root.openNote(idx) }
        onToggleDoneRequested: function(idx) { root.toggleDone(idx) }
        onTogglePinRequested: function(idx) { root.togglePin(idx) }
        onMoveRequested: function(idx, dir) { root.moveNote(idx, dir) }
        onRemoveRequested: function(idx) { root.removeNote(idx) }
      }
    }
  }
}
