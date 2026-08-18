import assert from "node:assert/strict";
import { createRequire } from "node:module";
const require = createRequire(import.meta.url);
const Model = require("../Model.js");

function createMockModel(initialItems = []) {
  const items = [...initialItems];
  return {
    get count() { return items.length; },
    get(i) { return items[i]; },
    set(i, val) { items[i] = val; },
    append(val) { items.push(val); },
    remove(i) { items.splice(i, 1); },
    move(from, to, count = 1) {
      const spliced = items.splice(from, count);
      items.splice(to, 0, ...spliced);
    },
    setProperty(i, prop, val) {
      if (items[i]) items[i][prop] = val;
    },
    _raw() { return items; }
  };
}

console.log("Running Model.js tests...");

// Test 1: Empty and corrupted inputs
{
  const empty = Model.parse("");
  assert.equal(empty.version, 2);
  assert.deepEqual(empty.notes, []);
  assert.equal(empty.settings, null);

  const corrupted = Model.parse("{invalid-json");
  assert.equal(corrupted.version, 2);
  assert.deepEqual(corrupted.notes, []);
}

// Test 2: Migration from v1 format (backward compatibility)
{
  const v1Json = JSON.stringify({
    version: 1,
    settings: { rotation: true, defaultColor: "#ffccbc", layout: "list" },
    notes: [
      { text: "Pagar Ártemis", color: "#ffccbc", label: "Contas", isTodo: false, done: false },
      { text: "Comprar pão", color: "", label: "", isTodo: true, done: true }
    ]
  });

  const parsed = Model.parse(v1Json);
  assert.equal(parsed.version, 2);
  assert.equal(parsed.notes.length, 2);
  assert.equal(parsed.notes[0].text, "Pagar Ártemis");
  assert.equal(parsed.notes[0].label, "Contas");
  assert.equal(parsed.notes[0].pinned, false);
  assert.ok(typeof parsed.notes[0].id === "string" && parsed.notes[0].id.startsWith("note-"));
  assert.ok(typeof parsed.notes[0].createdAt === "number");
  assert.ok(typeof parsed.notes[0].updatedAt === "number");
  assert.equal(parsed.settings.rotation, true);
  assert.equal(parsed.settings.layout, "list");
}

// Test 3: Serialization to v2
{
  const mock = createMockModel();
  Model.add(mock, "Nota 1", "#fff59d", "Trabalho", true, false);
  Model.add(mock, "Nota 2", "", "", false, true);

  assert.equal(mock.count, 2);
  const serialized = Model.serialize(mock, { rotation: false });
  const reParsed = JSON.parse(serialized);

  assert.equal(reParsed.version, 2);
  assert.equal(reParsed.notes.length, 2);
  assert.equal(reParsed.notes[0].text, "Nota 1");
  assert.equal(reParsed.notes[0].isTodo, true);
  assert.equal(reParsed.notes[0].pinned, false);
  assert.equal(reParsed.notes[1].pinned, true);
  assert.equal(reParsed.settings.rotation, false);
}

// Test 4: Updates and toggles
{
  const mock = createMockModel();
  Model.add(mock, "Tarefa", "#fff59d", "Inbox", true, false);
  assert.equal(mock.get(0).done, false);
  assert.equal(mock.get(0).pinned, false);

  Model.toggleDone(mock, 0);
  assert.equal(mock.get(0).done, true);

  Model.togglePin(mock, 0);
  assert.equal(mock.get(0).pinned, true);

  Model.update(mock, 0, "Tarefa Editada", "#b3e5fc", "Work", true, true, true);
  assert.equal(mock.get(0).text, "Tarefa Editada");
  assert.equal(mock.get(0).color, "#b3e5fc");
  assert.equal(mock.get(0).label, "Work");
}

// Test 5: todoCounts
{
  const mock = createMockModel();
  Model.add(mock, "N1", "", "", false);
  Model.add(mock, "T1", "", "", true);
  Model.add(mock, "T2", "", "", true);
  Model.toggleDone(mock, 1); // T1 is done

  const counts = Model.todoCounts(mock);
  assert.equal(counts.total, 2);
  assert.equal(counts.done, 1);
  assert.equal(counts.pending, 1);
}

// Test 6: uniqueLabels
{
  const mock = createMockModel();
  Model.add(mock, "N1", "", "Alpha");
  Model.add(mock, "N2", "", "Beta");
  Model.add(mock, "N3", "", "Alpha");
  Model.add(mock, "N4", "", "");

  const labels = Model.uniqueLabels(mock);
  assert.deepEqual(labels, ["Alpha", "Beta"]);
}

// Test 7: Reordering with & without filters
{
  const mock = createMockModel();
  Model.add(mock, "A1", "", "A");
  Model.add(mock, "B1", "", "B");
  Model.add(mock, "A2", "", "A");

  // Move A1 down in filtered view "A" -> should jump over B1 to index 2
  assert.equal(Model.canMove(mock, 0, 1, "A"), true);
  const target = Model.moveRelative(mock, 0, 1, "A");
  assert.equal(target, 2);
  assert.equal(mock.get(2).text, "A1");
  assert.equal(mock.get(0).text, "B1");
  assert.equal(mock.get(1).text, "A2");
}

console.log("All Model.js tests passed successfully! ✅");
