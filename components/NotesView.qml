import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons

ScrollView {
  id: root
  width: parent.width
  clip: true
  ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
  ScrollBar.vertical.policy: notesGrid.implicitHeight > height
    ? ScrollBar.AlwaysOn : ScrollBar.AsNeeded

  property var notesModel: null
  property color barForeground: "#ffffff"
  property string layoutMode: "grid" // "grid" | "list"
  property bool rotationEnabled: true
  property string activeLabelFilter: ""

  readonly property real gridImplicitHeight: notesGrid.implicitHeight

  signal openNote(int index)
  signal toggleDone(int index)
  signal moveNote(int index, int direction)
  signal removeNote(int index)

  function scrollBy(dy) {
    if (root.Flickable.flickable) {
      var flick = root.Flickable.flickable
      flick.contentY = Math.max(0, Math.min(
        flick.contentY + dy,
        Math.max(0, flick.contentHeight - flick.height)
      ))
    }
  }

  WheelHandler {
    target: root
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: function(event) {
      var delta = event.angleDelta.y
      if (delta !== 0) {
        root.scrollBy(-(delta / 120) * Style.space(60))
      }
    }
  }

  GridLayout {
    id: notesGrid
    width: root.availableWidth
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
        onMoveRequested: function(idx, dir) { root.moveNote(idx, dir) }
        onRemoveRequested: function(idx) { root.removeNote(idx) }
      }
    }
  }
}
