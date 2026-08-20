function generateId() {
  return "note-" + Date.now().toString(36) + "-" + Math.random().toString(36).substring(2, 8)
}

function parse(raw) {
  var empty = { version: 2, settings: null, notes: [] }
  if (!raw || raw.trim().length === 0) return empty

  var data
  try {
    data = JSON.parse(raw)
  } catch (e) {
    console.warn("papyrus: could not parse state file:", e)
    return empty
  }

  var notes = []
  var stored = data && data.notes
  var now = Date.now()

  if (stored && stored.length !== undefined) {
    for (var i = 0; i < stored.length; i++) {
      var n = stored[i]
      if (!n || typeof n.text !== "string" || n.text.trim().length === 0) continue

      var createdAt = typeof n.createdAt === "number" && !isNaN(n.createdAt) ? n.createdAt : now
      var updatedAt = typeof n.updatedAt === "number" && !isNaN(n.updatedAt) ? n.updatedAt : createdAt

      notes.push({
        id: typeof n.id === "string" && n.id.length > 0 ? n.id : generateId(),
        text: n.text,
        color: typeof n.color === "string" ? n.color : "",
        label: typeof n.label === "string" ? n.label : "",
        isTodo: typeof n.isTodo === "boolean" ? n.isTodo : false,
        done: typeof n.done === "boolean" ? n.done : false,
        pinned: typeof n.pinned === "boolean" ? n.pinned : false,
        createdAt: createdAt,
        updatedAt: updatedAt
      })
    }
  }

  return {
    version: 2,
    settings: (data && data.settings) || null,
    notes: notes
  }
}

function serialize(model, settings) {
  var notes = []
  for (var i = 0; i < model.count; i++) {
    var item = model.get(i)
    notes.push({
      id: item.id || generateId(),
      text: item.text || "",
      color: item.color || "",
      label: item.label || "",
      isTodo: !!item.isTodo,
      done: !!item.done,
      pinned: !!item.pinned,
      createdAt: typeof item.createdAt === "number" ? item.createdAt : Date.now(),
      updatedAt: typeof item.updatedAt === "number" ? item.updatedAt : Date.now()
    })
  }
  return JSON.stringify({ version: 2, settings: settings || {}, notes: notes }, null, 2) + "\n"
}

function matchesFilterAndSearch(item, filterLabel, searchQuery) {
  if (!item) return false
  if (filterLabel && filterLabel.length > 0 && item.label !== filterLabel) {
    return false
  }
  if (searchQuery && searchQuery.trim().length > 0) {
    var q = searchQuery.trim().toLowerCase()
    if (q === ":todo" || q === "is:todo") {
      return !!item.isTodo
    }
    if (q === ":done" || q === "is:done") {
      return !!item.isTodo && !!item.done
    }
    if (q === ":pending" || q === "is:pending") {
      return !!item.isTodo && !item.done
    }
    var matchText = item.text && item.text.toLowerCase().indexOf(q) !== -1
    var matchLabel = item.label && item.label.toLowerCase().indexOf(q) !== -1
    if (!matchText && !matchLabel) return false
  }
  return true
}

function add(model, text, color, label, isTodo, pinned) {
  var now = Date.now()
  var newNote = {
    id: generateId(),
    text: text,
    color: color || "",
    label: label || "",
    isTodo: !!isTodo,
    done: false,
    pinned: !!pinned,
    createdAt: now,
    updatedAt: now
  }
  if (pinned) {
    var insertIdx = 0
    for (var i = 0; i < model.count; i++) {
      if (model.get(i).pinned) insertIdx = i + 1
      else break
    }
    model.insert(insertIdx, newNote)
  } else {
    model.append(newNote)
  }
  return newNote
}

function update(model, index, text, color, label, isTodo, done, pinned) {
  if (!model || index === undefined || index < 0 || index >= model.count) return
  var item = model.get(index)
  var now = Date.now()
  model.set(index, {
    id: item.id || generateId(),
    text: text !== undefined ? text : item.text,
    color: color !== undefined ? color : item.color,
    label: label !== undefined ? label : (item.label || ""),
    isTodo: isTodo !== undefined ? !!isTodo : !!item.isTodo,
    done: done !== undefined ? !!done : !!item.done,
    pinned: pinned !== undefined ? !!pinned : !!item.pinned,
    createdAt: item.createdAt || now,
    updatedAt: now
  })
}

function toggleDone(model, index) {
  if (!model || index === undefined || index < 0 || index >= model.count) return
  var item = model.get(index)
  model.setProperty(index, "done", !item.done)
  model.setProperty(index, "updatedAt", Date.now())
}

function togglePin(model, index) {
  if (!model || index === undefined || index < 0 || index >= model.count) return index
  var item = model.get(index)
  var newPinned = !item.pinned
  model.setProperty(index, "pinned", newPinned)
  model.setProperty(index, "updatedAt", Date.now())

  var pinnedCount = 0
  for (var i = 0; i < model.count; i++) {
    if (i !== index && model.get(i).pinned) pinnedCount++
  }

  var targetIdx = pinnedCount
  if (index !== targetIdx) {
    model.move(index, targetIdx, 1)
    return targetIdx
  }
  return index
}

function remove(model, index) {
  if (!model || index === undefined || index < 0 || index >= model.count) return
  model.remove(index)
}

function move(model, fromIndex, toIndex) {
  if (!model || fromIndex === undefined || toIndex === undefined) return
  if (fromIndex < 0 || fromIndex >= model.count) return
  if (toIndex < 0 || toIndex >= model.count) return
  if (fromIndex === toIndex) return
  model.move(fromIndex, toIndex, 1)
}

function canMove(model, index, direction, filterLabel, searchQuery) {
  if (!model || index === undefined || index < 0 || index >= model.count) return false
  var currentItem = model.get(index)
  var currentPinned = !!currentItem.pinned

  var i = index + direction
  while (i >= 0 && i < model.count) {
    var targetItem = model.get(i)
    if (!!targetItem.pinned === currentPinned && matchesFilterAndSearch(targetItem, filterLabel, searchQuery)) {
      return true
    }
    i += direction
  }
  return false
}

function moveRelative(model, index, direction, filterLabel, searchQuery) {
  if (!model || index === undefined || index < 0 || index >= model.count) return -1
  var currentItem = model.get(index)
  var currentPinned = !!currentItem.pinned

  var i = index + direction
  while (i >= 0 && i < model.count) {
    var targetItem = model.get(i)
    if (!!targetItem.pinned === currentPinned && matchesFilterAndSearch(targetItem, filterLabel, searchQuery)) {
      model.move(index, i, 1)
      return i
    }
    i += direction
  }
  return index
}

function uniqueLabels(model) {
  var seen = {}
  var labels = []
  for (var i = 0; i < model.count; i++) {
    var label = model.get(i).label
    if (label && label.length > 0 && !seen[label]) {
      seen[label] = true
      labels.push(label)
    }
  }
  return labels
}

function todoCounts(model) {
  var total = 0
  var done = 0
  for (var i = 0; i < model.count; i++) {
    var item = model.get(i)
    if (item.isTodo) {
      total++
      if (item.done) done++
    }
  }
  return {
    total: total,
    done: done,
    pending: total - done
  }
}

if (typeof module !== "undefined" && module.exports) {
  module.exports = {
    generateId: generateId,
    parse: parse,
    serialize: serialize,
    matchesFilterAndSearch: matchesFilterAndSearch,
    add: add,
    update: update,
    toggleDone: toggleDone,
    togglePin: togglePin,
    remove: remove,
    move: move,
    canMove: canMove,
    moveRelative: moveRelative,
    uniqueLabels: uniqueLabels,
    todoCounts: todoCounts
  }
}