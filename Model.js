function load(model) {
  // Estado em memória por enquanto.
}

function add(model, text, color, label) {
  model.append({ text: text, color: color, label: label || "" })
}

function update(model, index, text, color, label) {
  model.set(index, { text: text, color: color, label: label || "" })
}

function remove(model, index) {
  model.remove(index)
}