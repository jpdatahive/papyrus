import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "Model.js" as Model

Panel {
  id: root
  moduleName: "sisyphus.papyrus"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  readonly property int noteCount: notesModel.count

  // Preferências (sessão)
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

  function addNote(text, label) {
    if (text.trim().length === 0) return
    Model.add(notesModel, text.trim(), selectedNewColor, label.trim(), newIsTodo)
    inputField.text = ""
    labelField.text = ""
    newIsTodo = false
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
    openNoteIndex = index
  }

  function closeNote(save) {
    if (save && openNoteIndex >= 0) {
      Model.update(notesModel, openNoteIndex, draftText, draftColor, draftLabel, draftIsTodo, draftDone)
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
      return headerColumn.implicitHeight + Style.space(10) + settingsColumn.implicitHeight
    }
    var baseH = headerColumn.implicitHeight + Style.space(10) + noteFormColumn.implicitHeight
    if (root.availableLabels.length > 0) {
      baseH += Style.space(10) + labelFilterRow.implicitHeight
    }
    var notesH = notesGrid.implicitHeight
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
        if (dy !== 0 && root.openNoteIndex === -1 && notesScroll.Flickable.flickable) {
          var flick = notesScroll.Flickable.flickable
          flick.contentY = Math.max(0, Math.min(
            flick.contentY + dy * Style.space(60),
            Math.max(0, flick.contentHeight - flick.height)
          ))
        }
      }

      Column {
        id: content
        width: parent.width
        height: parent.height
        spacing: Style.space(10)
        visible: root.openNoteIndex === -1

        // Header + tabs
        Column {
          id: headerColumn
          width: parent.width
          spacing: Style.space(8)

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
                onClicked: root.activeTab = "notes"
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
                onClicked: root.activeTab = "settings"
              }
            }
          }
        }

        // ----- Aba Notes -----
        Column {
          id: notesTab
          width: parent.width
          height: Math.max(0, content.height - headerColumn.height - content.spacing)
          spacing: Style.space(10)
          visible: root.activeTab === "notes"

          readonly property real availableNotesHeight: Math.max(
            0,
            height - noteFormColumn.height - (labelFilterRow.visible ? labelFilterRow.height + spacing : 0) - spacing
          )

          Column {
            id: noteFormColumn
            width: parent.width
            spacing: Style.space(6)

            TextField {
              id: inputField
              width: parent.width
              placeholderText: "New sticky note…"
              onAccepted: root.addNote(text, labelField.text)
            }

            TextField {
              id: labelField
              width: parent.width
              placeholderText: "Label (optional)"
              onAccepted: root.addNote(inputField.text, labelField.text)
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
                  border.width: root.selectedNewColor === modelData ? 2 : 0
                  border.color: root.barForeground

                  MouseArea {
                    anchors.fill: parent
                    onClicked: root.selectedNewColor = modelData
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
                  onClicked: root.selectedNewColor = ""
                }
              }

              Item { Layout.fillWidth: true }
            }

            RowLayout {
              width: parent.width
              spacing: Style.space(6)

              CheckBox {
                id: newTodoCheck
                checked: root.newIsTodo
                onCheckedChanged: root.newIsTodo = checked
              }

              Text {
                text: "To-do"
                font.pixelSize: Style.font.caption
                color: root.barForeground
              }

              Item { Layout.fillWidth: true }

              Button {
                text: "Add"
                onClicked: root.addNote(inputField.text, labelField.text)
              }
            }
          }

          // Filtro por label
          Row {
            id: labelFilterRow
            width: parent.width
            spacing: Style.space(4)
            visible: root.availableLabels.length > 0

            Rectangle {
              height: 22
              width: allLabel.implicitWidth + Style.space(12)
              radius: 11
              color: root.activeLabelFilter === "" ? "#333333" : "transparent"
              border.width: root.activeLabelFilter === "" ? 0 : 1
              border.color: root.barForeground

              Text {
                id: allLabel
                anchors.centerIn: parent
                text: "All"
                font.pixelSize: Style.font.caption
                color: root.activeLabelFilter === "" ? "#ffffff" : root.barForeground
              }

              MouseArea {
                anchors.fill: parent
                onClicked: root.activeLabelFilter = ""
              }
            }

            Repeater {
              model: root.availableLabels
              delegate: Rectangle {
                height: 22
                width: labelChipText.implicitWidth + Style.space(12)
                radius: 11
                color: root.activeLabelFilter === modelData ? "#333333" : "transparent"
                border.width: root.activeLabelFilter === modelData ? 0 : 1
                border.color: root.barForeground

                Text {
                  id: labelChipText
                  anchors.centerIn: parent
                  text: modelData
                  font.pixelSize: Style.font.caption
                  color: root.activeLabelFilter === modelData ? "#ffffff" : root.barForeground
                }

                MouseArea {
                  anchors.fill: parent
                  onClicked: root.activeLabelFilter = modelData
                }
              }
            }
          }

          ScrollView {
            id: notesScroll
            width: parent.width
            height: Math.min(notesGrid.implicitHeight, notesTab.availableNotesHeight)
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: notesGrid.implicitHeight > height
              ? ScrollBar.AlwaysOn : ScrollBar.AsNeeded

            WheelHandler {
              target: notesScroll
              acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
              onWheel: function(event) {
                if (notesScroll.Flickable.flickable) {
                  var flick = notesScroll.Flickable.flickable
                  var delta = event.angleDelta.y
                  if (delta !== 0) {
                    flick.contentY = Math.max(0, Math.min(
                      flick.contentY - (delta / 120) * Style.space(60),
                      Math.max(0, flick.contentHeight - flick.height)
                    ))
                  }
                }
              }
            }

            GridLayout {
              id: notesGrid
              width: notesScroll.availableWidth
              columns: root.layoutMode === "grid" ? 2 : 1
              rowSpacing: Style.space(8)
              columnSpacing: Style.space(8)

              Repeater {
                model: notesModel
                delegate: Rectangle {
                  id: card
                  readonly property bool hasColor: model.color && model.color.length > 0
                  readonly property color noteTextColor: card.hasColor ? "#333333" : root.barForeground
                  readonly property bool matchesFilter: root.activeLabelFilter === "" || model.label === root.activeLabelFilter

                  visible: card.matchesFilter
                  Layout.preferredWidth: card.matchesFilter
                    ? (root.layoutMode === "grid" ? (notesGrid.width - Style.space(8)) / 2 : notesGrid.width)
                    : 0
                  Layout.preferredHeight: card.matchesFilter ? 100 : 0
                  Layout.fillWidth: root.layoutMode === "list" && card.matchesFilter
                  radius: 4
                  color: card.hasColor ? model.color : "transparent"
                  border.width: card.hasColor ? 0 : 1
                  border.color: root.barForeground
                  rotation: root.rotationEnabled
                    ? (index % 2 === 0 ? -2 : 2) : 0

                  Behavior on rotation {
                    NumberAnimation { duration: 150 }
                  }

                  // Corpo do card — clique abre a nota
                  MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.openNote(index)
                  }

                  Column {
                    anchors.fill: parent
                    anchors.margins: Style.space(8)
                    anchors.topMargin: Style.space(22)
                    spacing: Style.space(4)

                    Rectangle {
                      visible: model.label && model.label.length > 0
                      width: labelText.implicitWidth + Style.space(8)
                      height: labelText.implicitHeight + Style.space(2)
                      radius: 8
                      color: card.noteTextColor

                      Text {
                        id: labelText
                        anchors.centerIn: parent
                        text: model.label
                        color: card.hasColor ? model.color : "#ffffff"
                        font.pixelSize: Style.font.caption
                      }
                    }

                    Text {
                      width: parent.width
                      text: model.text
                      wrapMode: Text.WordWrap
                      maximumLineCount: 3
                      elide: Text.ElideRight
                      color: card.noteTextColor
                      font.pixelSize: Style.font.body
                      font.strikeout: model.isTodo && model.done
                      opacity: model.isTodo && model.done ? 0.5 : 1.0
                    }
                  }

                  // Checkbox de to-do — canto esquerdo
                  Rectangle {
                    visible: model.isTodo
                    width: 14
                    height: 14
                    radius: 3
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.margins: Style.space(4)
                    color: model.done ? "#333333" : "transparent"
                    border.width: model.done ? 0 : 1.5
                    border.color: card.noteTextColor

                    Text {
                      anchors.centerIn: parent
                      visible: model.done
                      text: "✓"
                      font.pixelSize: 9
                      color: "#ffffff"
                    }

                    MouseArea {
                      anchors.fill: parent
                      cursorShape: Qt.PointingHandCursor
                      onClicked: root.toggleDone(index)
                    }
                  }

                  // Botões de ação no canto direito: Mover Anterior, Mover Próximo, Remover
                  Row {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: Style.space(4)
                    spacing: Style.space(3)

                    // Mover para trás / cima
                    Rectangle {
                      id: movePrevBtn
                      width: 16
                      height: 16
                      radius: 8
                      readonly property bool canMove: Model.canMove(notesModel, index, -1, root.activeLabelFilter)
                      visible: notesModel.count > 1
                      opacity: canMove ? (movePrevMouse.containsMouse ? 1.0 : 0.75) : 0.25
                      color: movePrevMouse.containsMouse && canMove ? "#0000004d" : "#00000026"

                      Text {
                        anchors.centerIn: parent
                        text: root.layoutMode === "grid" ? "‹" : "▲"
                        font.pixelSize: 9
                        font.bold: true
                        color: card.noteTextColor
                      }

                      MouseArea {
                        id: movePrevMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: movePrevBtn.canMove ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                          if (movePrevBtn.canMove) root.moveNote(index, -1)
                        }
                      }
                    }

                    // Mover para frente / baixo
                    Rectangle {
                      id: moveNextBtn
                      width: 16
                      height: 16
                      radius: 8
                      readonly property bool canMove: Model.canMove(notesModel, index, 1, root.activeLabelFilter)
                      visible: notesModel.count > 1
                      opacity: canMove ? (moveNextMouse.containsMouse ? 1.0 : 0.75) : 0.25
                      color: moveNextMouse.containsMouse && canMove ? "#0000004d" : "#00000026"

                      Text {
                        anchors.centerIn: parent
                        text: root.layoutMode === "grid" ? "›" : "▼"
                        font.pixelSize: 9
                        font.bold: true
                        color: card.noteTextColor
                      }

                      MouseArea {
                        id: moveNextMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: moveNextBtn.canMove ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                          if (moveNextBtn.canMove) root.moveNote(index, 1)
                        }
                      }
                    }

                    // "x" de remoção
                    Rectangle {
                      id: removeBtn
                      width: 16
                      height: 16
                      radius: 8
                      color: removeMouse.containsMouse ? "#0000004d" : "#00000026"

                      Text {
                        anchors.centerIn: parent
                        text: "×"
                        font.pixelSize: 11
                        color: card.noteTextColor
                      }

                      MouseArea {
                        id: removeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.removeNote(index)
                      }
                    }
                  }
                }
              }
            }
          }
        }

        // ----- Aba Settings -----
        Column {
          id: settingsColumn
          width: parent.width
          spacing: Style.space(14)
          visible: root.activeTab === "settings"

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
                onCheckedChanged: root.rotationEnabled = checked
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
                    onClicked: root.defaultColor = modelData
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
                  onClicked: root.defaultColor = ""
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
                  onClicked: root.layoutMode = "grid"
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
                  onClicked: root.layoutMode = "list"
                }
              }
            }
          }
        }
      }

      // ----- Nota aberta em tela cheia -----
      Column {
        id: detailView
        width: parent.width
        spacing: Style.space(8)
        visible: root.openNoteIndex !== -1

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
              onClicked: root.closeNote(true)
            }
          }

          Item { Layout.fillWidth: true }

          Row {
            spacing: Style.space(8)
            visible: notesModel.count > 1

            Text {
              id: detailMovePrev
              text: "‹ Move earlier"
              color: root.barForeground
              font.pixelSize: Style.font.caption
              font.underline: true
              readonly property bool canMove: Model.canMove(notesModel, root.openNoteIndex, -1, "")
              opacity: canMove ? (detailMovePrevMouse.containsMouse ? 1.0 : 0.75) : 0.3
              enabled: canMove

              MouseArea {
                id: detailMovePrevMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: detailMovePrev.canMove ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: if (detailMovePrev.canMove) {
                  root.closeNote(true)
                  var prevIdx = Model.moveRelative(notesModel, root.openNoteIndex, -1, "")
                  if (prevIdx !== -1) {
                    root.openNote(prevIdx)
                    root.saveState()
                  }
                }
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
              readonly property bool canMove: Model.canMove(notesModel, root.openNoteIndex, 1, "")
              opacity: canMove ? (detailMoveNextMouse.containsMouse ? 1.0 : 0.75) : 0.3
              enabled: canMove

              MouseArea {
                id: detailMoveNextMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: detailMoveNext.canMove ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: if (detailMoveNext.canMove) {
                  root.closeNote(true)
                  var nextIdx = Model.moveRelative(notesModel, root.openNoteIndex, 1, "")
                  if (nextIdx !== -1) {
                    root.openNote(nextIdx)
                    root.saveState()
                  }
                }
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
              onClicked: {
                const idx = root.openNoteIndex
                root.openNoteIndex = -1
                root.removeNote(idx)
              }
            }
          }
        }

        RowLayout {
          width: parent.width
          spacing: Style.space(6)
          visible: root.draftIsTodo

          CheckBox {
            checked: root.draftDone
            onCheckedChanged: root.draftDone = checked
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
            text: root.draftText
            wrapMode: TextArea.Wrap
            font.pixelSize: Style.font.body
            onTextChanged: root.draftText = text
          }
        }

        TextField {
          id: detailLabelField
          width: parent.width
          placeholderText: "Label (optional)"
          text: root.draftLabel
          onTextChanged: root.draftLabel = text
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
                onClicked: root.draftColor = modelData
              }
            }
          }

          Rectangle {
            width: 18
            height: 18
            radius: 9
            color: "transparent"
            border.width: 1
            border.color: root.barForeground

            Text {
              anchors.centerIn: parent
              text: "×"
              font.pixelSize: 10
              color: root.barForeground
            }

            MouseArea {
              anchors.fill: parent
              onClicked: root.draftColor = ""
            }
          }

          Item { Layout.fillWidth: true }

          CheckBox {
            checked: root.draftIsTodo
            onCheckedChanged: root.draftIsTodo = checked
          }

          Text {
            text: "To-do"
            font.pixelSize: Style.font.caption
            color: root.barForeground
          }
        }
      }
    }
  }
}