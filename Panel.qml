import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "Model.js" as Model
import "./components"

Panel {
  id: root
  moduleName: "sisyphus.papyrus"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  readonly property int noteCount: notesModel.count

  // Preferências
  property string activeTab: "notes" // "notes" | "settings"
  property bool rotationEnabled: true
  property string defaultColor: stickyColors[0] // "" = sem cor
  property string layoutMode: "grid" // "grid" | "list"

  // Filtro por label
  property string activeLabelFilter: "" // "" = todas
  property var availableLabels: []

  // Composição de nova nota
  property string selectedNewColor: defaultColor
  property bool newIsTodo: false

  // Nota aberta em tela cheia dentro do painel
  property int openNoteIndex: -1
  property string draftText: ""
  property string draftColor: ""
  property string draftLabel: ""
  property bool draftIsTodo: false
  property bool draftDone: false
  property bool draftPinned: false

  readonly property var stickyColors: [
    "#fff59d", "#ffccbc", "#c8e6c9", "#b3e5fc", "#e1bee7"
  ]

  function open() {
    root.controller.show()
  }

  function close() {
    root.controller.hide()
  }

  function switchPanel(direction) {
    if (root.bar && typeof root.bar.switchPanelFrom === "function")
      return root.bar.switchPanelFrom(root.hostWidget || root, direction)
    return false
  }

  ListModel { id: notesModel }

  function refreshLabels() {
    availableLabels = Model.uniqueLabels(notesModel)
  }

  // Persistência em disco
  readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/omarchy"
  readonly property string statePath: stateDir + "/papyrus-notes.json"
  property bool stateLoaded: false

  FileView {
    id: stateFile
    path: root.statePath
    watchChanges: false
    printErrors: false
    onLoaded: root.hydrate(text())
    onLoadFailed: root.hydrate("")
  }

  Process {
    id: mkdirProc
    command: ["mkdir", "-p", root.stateDir]
    running: false
  }

  Component.onCompleted: {
    mkdirProc.running = true
    Qt.callLater(function() { stateFile.reload() })
  }

  function hydrate(raw) {
    if (stateLoaded) return
    const parsed = Model.parse(raw)
    for (let i = 0; i < parsed.notes.length; i++) notesModel.append(parsed.notes[i])
    const s = parsed.settings
    if (s) {
      if (typeof s.rotation === "boolean") rotationEnabled = s.rotation
      if (typeof s.defaultColor === "string") defaultColor = s.defaultColor
      if (s.layout === "grid" || s.layout === "list") layoutMode = s.layout
    }
    stateLoaded = true
    refreshLabels()
  }

  function saveState() {
    if (!stateLoaded) return
    stateFile.setText(Model.serialize(notesModel, {
      rotation: rotationEnabled,
      defaultColor: defaultColor,
      layout: layoutMode
    }))
  }

  function addNote(text, label, color, isTodo) {
    if (!text || text.trim().length === 0) return
    Model.add(notesModel, text.trim(), color !== undefined ? color : selectedNewColor, label ? label.trim() : "", isTodo)
    refreshLabels()
    saveState()
  }

  function removeNote(index) {
    if (openNoteIndex === index) openNoteIndex = -1
    Model.remove(notesModel, index)
    refreshLabels()
    saveState()
  }

  function moveNote(index, direction) {
    const targetIdx = Model.moveRelative(notesModel, index, direction, activeLabelFilter)
    if (targetIdx !== -1 && targetIdx !== index) {
      if (openNoteIndex === index) openNoteIndex = targetIdx
      saveState()
    }
  }

  function toggleDone(index) {
    Model.toggleDone(notesModel, index)
    saveState()
  }

  function openNote(index) {
    const item = notesModel.get(index)
    draftText = item.text
    draftColor = item.color
    draftLabel = item.label
    draftIsTodo = item.isTodo
    draftDone = item.done
    draftPinned = item.pinned
    openNoteIndex = index
  }

  function closeNote(save) {
    if (save && openNoteIndex >= 0) {
      Model.update(notesModel, openNoteIndex, draftText, draftColor, draftLabel, draftIsTodo, draftDone, draftPinned)
      refreshLabels()
      saveState()
    }
    openNoteIndex = -1
  }

  onDefaultColorChanged: {
    selectedNewColor = defaultColor
    saveState()
  }
  onRotationEnabledChanged: saveState()
  onLayoutModeChanged: saveState()

  readonly property real activeViewHeight: {
    if (root.openNoteIndex !== -1) {
      return detailView.implicitHeight
    }
    if (root.activeTab === "settings") {
      return headerBar.implicitHeight + Style.space(10) + settingsView.implicitHeight
    }
    var baseH = headerBar.implicitHeight + Style.space(10) + noteForm.implicitHeight
    if (root.availableLabels.length > 0) {
      baseH += Style.space(10) + labelFilter.implicitHeight
    }
    var notesH = notesView.gridImplicitHeight
    return baseH + (notesH > 0 ? Style.space(10) + notesH : 0)
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.hostWidget || root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(340))
    contentHeight: panel.fittedContentHeight(root.activeViewHeight, Style.space(560))

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: {
        if (root.openNoteIndex >= 0) root.closeNote(true)
        else root.close()
      }
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onMoveRequested: function(dx, dy) {
        if (dy !== 0 && root.openNoteIndex === -1) {
          notesView.scrollBy(dy * Style.space(60))
        }
      }

      Column {
        id: content
        width: parent.width
        height: parent.height
        spacing: Style.space(10)
        visible: root.openNoteIndex === -1

        HeaderBar {
          id: headerBar
          barForeground: root.barForeground
          activeTab: root.activeTab
          onTabSelected: function(tab) { root.activeTab = tab }
        }

        // ----- Aba Notes -----
        Column {
          id: notesTab
          width: parent.width
          height: Math.max(0, content.height - headerBar.height - content.spacing)
          spacing: Style.space(10)
          visible: root.activeTab === "notes"

          readonly property real availableNotesHeight: Math.max(
            0,
            height - noteForm.height - (labelFilter.visible ? labelFilter.height + spacing : 0) - spacing
          )

          NoteForm {
            id: noteForm
            barForeground: root.barForeground
            stickyColors: root.stickyColors
            selectedColor: root.selectedNewColor
            isTodo: root.newIsTodo
            onAddRequested: function(text, label, color, isTodo) {
              root.addNote(text, label, color, isTodo)
            }
          }

          LabelFilterRow {
            id: labelFilter
            barForeground: root.barForeground
            availableLabels: root.availableLabels
            activeLabel: root.activeLabelFilter
            onFilterChanged: function(label) { root.activeLabelFilter = label }
          }

          NotesView {
            id: notesView
            height: Math.min(gridImplicitHeight, notesTab.availableNotesHeight)
            notesModel: notesModel
            barForeground: root.barForeground
            layoutMode: root.layoutMode
            rotationEnabled: root.rotationEnabled
            activeLabelFilter: root.activeLabelFilter

            onOpenNote: function(idx) { root.openNote(idx) }
            onToggleDone: function(idx) { root.toggleDone(idx) }
            onMoveNote: function(idx, dir) { root.moveNote(idx, dir) }
            onRemoveNote: function(idx) { root.removeNote(idx) }
          }
        }

        // ----- Aba Settings -----
        SettingsView {
          id: settingsView
          visible: root.activeTab === "settings"
          barForeground: root.barForeground
          stickyColors: root.stickyColors
          rotationEnabled: root.rotationEnabled
          defaultColor: root.defaultColor
          layoutMode: root.layoutMode

          onRotationToggled: function(enabled) { root.rotationEnabled = enabled }
          onDefaultColorSelected: function(color) { root.defaultColor = color }
          onLayoutModeSelected: function(mode) { root.layoutMode = mode }
        }
      }

      // ----- Detalhe de Nota Aberta -----
      NoteDetailView {
        id: detailView
        visible: root.openNoteIndex !== -1
        barForeground: root.barForeground
        stickyColors: root.stickyColors
        notesModel: notesModel
        openNoteIndex: root.openNoteIndex

        draftText: root.draftText
        draftColor: root.draftColor
        draftLabel: root.draftLabel
        draftIsTodo: root.draftIsTodo
        draftDone: root.draftDone
        draftPinned: root.draftPinned

        onDraftTextChanged: root.draftText = draftText
        onDraftColorChanged: root.draftColor = draftColor
        onDraftLabelChanged: root.draftLabel = draftLabel
        onDraftIsTodoChanged: root.draftIsTodo = draftIsTodo
        onDraftDoneChanged: root.draftDone = draftDone
        onDraftPinnedChanged: root.draftPinned = draftPinned

        onBackRequested: root.closeNote(true)
        onDeleteRequested: {
          const idx = root.openNoteIndex
          root.openNoteIndex = -1
          root.removeNote(idx)
        }
        onMoveRequested: function(direction) {
          root.closeNote(true)
          var targetIdx = Model.moveRelative(notesModel, root.openNoteIndex, direction, "")
          if (targetIdx !== -1) {
            root.openNote(targetIdx)
            root.saveState()
          }
        }
      }
    }
  }
}