function parse(raw) {
  var empty = { settings: null, notes: [] }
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
  if (stored && stored.length !== undefined) {
    for (var i = 0; i < stored.length; i++) {
      var n = stored[i]
      if (!n || typeof n.text !== "string" || n.text.trim().length === 0) continue
      notes.push({
        text: n.text,
        color: typeof n.color === "string" ? n.color : "",
        label: typeof n.label === "string" ? n.label : "",
        isTodo: typeof n.isTodo === "boolean" ? n.isTodo : false,
        done: typeof n.done === "boolean" ? n.done : false
      })
    }
  }

  return { settings: (data && data.settings) || null, notes: notes }
}

function serialize(model, settings) {
  var notes = []
  for (var i = 0; i < model.count; i++) {
    var item = model.get(i)
    notes.push({
      text: item.text,
      color: item.color,
      label: item.label,
      isTodo: item.isTodo,
      done: item.done
    })
  }
  return JSON.stringify({ version: 1, settings: settings, notes: notes }, null, 2) + "\n"
}

function add(model, text, color, label, isTodo) {
  model.append({
    text: text,
    color: color,
    label: label || "",
    isTodo: !!isTodo,
    done: false
  })
}

function update(model, index, text, color, label, isTodo, done) {
  model.set(index, {
    text: text,
    color: color,
    label: label || "",
    isTodo: !!isTodo,
    done: !!done
  })
}

function toggleDone(model, index) {
  var item = model.get(index)
  model.setProperty(index, "done", !item.done)
}

function remove(model, index) {
  model.remove(index)
}

function move(model, fromIndex, toIndex) {
  if (!model || fromIndex === undefined || toIndex === undefined) return
  if (fromIndex < 0 || fromIndex >= model.count) return
  if (toIndex < 0 || toIndex >= model.count) return
  if (fromIndex === toIndex) return
  model.move(fromIndex, toIndex, 1)
}

function canMove(model, index, direction, filterLabel) {
  if (!model || index === undefined || index < 0 || index >= model.count) return false
  if (!filterLabel || filterLabel.length === 0) {
    var target = index + direction
    return target >= 0 && target < model.count
  }
  if (direction < 0) {
    for (var i = index - 1; i >= 0; i--) {
      if (model.get(i).label === filterLabel) return true
    }
  } else {
    for (var j = index + 1; j < model.count; j++) {
      if (model.get(j).label === filterLabel) return true
    }
  }
  return false
}

function moveRelative(model, index, direction, filterLabel) {
  if (!model || index === undefined || index < 0 || index >= model.count) return -1
  if (!filterLabel || filterLabel.length === 0) {
    var target = index + direction
    if (target >= 0 && target < model.count) {
      model.move(index, target, 1)
      return target
    }
    return index
  }

  var targetIdx = -1
  if (direction < 0) {
    for (var i = index - 1; i >= 0; i--) {
      if (model.get(i).label === filterLabel) {
        targetIdx = i
        break
      }
    }
  } else {
    for (var j = index + 1; j < model.count; j++) {
      if (model.get(j).label === filterLabel) {
        targetIdx = j
        break
      }
    }
  }

  if (targetIdx !== -1) {
    model.move(index, targetIdx, 1)
    return targetIdx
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