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
    insert(i, val) { items.splice(i, 0, val); },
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
  assert.equal(reParsed.notes[0].pinned, true); // Pinned was inserted at 0
  assert.equal(reParsed.notes[1].pinned, false);
}

// Test 4: Search & Filter Matching
{
  const item1 = { text: "Revisar relatório trimestral", label: "Finanças", isTodo: false, done: false };
  const item2 = { text: "Comprar leite e café", label: "Pessoal", isTodo: true, done: false };
  const item3 = { text: "Pagar internet", label: "Contas", isTodo: true, done: true };

  assert.equal(Model.matchesFilterAndSearch(item1, "", ""), true);
  assert.equal(Model.matchesFilterAndSearch(item1, "Finanças", ""), true);
  assert.equal(Model.matchesFilterAndSearch(item1, "Pessoal", ""), false);
  assert.equal(Model.matchesFilterAndSearch(item1, "", "relatório"), true);
  assert.equal(Model.matchesFilterAndSearch(item1, "", "LEITE"), false);
  assert.equal(Model.matchesFilterAndSearch(item1, "Finanças", "relatório"), true);
  assert.equal(Model.matchesFilterAndSearch(item1, "Finanças", "café"), false);

  // Todo filter shortcuts
  assert.equal(Model.matchesFilterAndSearch(item1, "", "is:todo"), false);
  assert.equal(Model.matchesFilterAndSearch(item2, "", "is:todo"), true);
  assert.equal(Model.matchesFilterAndSearch(item3, "", ":todo"), true);

  assert.equal(Model.matchesFilterAndSearch(item2, "", "is:pending"), true);
  assert.equal(Model.matchesFilterAndSearch(item3, "", "is:pending"), false);
  assert.equal(Model.matchesFilterAndSearch(item2, "", ":done"), false);
  assert.equal(Model.matchesFilterAndSearch(item3, "", ":done"), true);
}

// Test 5: Pin and Unpin positioning
{
  const mock = createMockModel();
  Model.add(mock, "Normal 1", "", "", false, false);
  Model.add(mock, "Normal 2", "", "", false, false);
  Model.add(mock, "Normal 3", "", "", false, false);

  // Pin "Normal 2" (currently index 1) -> moves to index 0
  const pinnedIdx = Model.togglePin(mock, 1);
  assert.equal(pinnedIdx, 0);
  assert.equal(mock.get(0).text, "Normal 2");
  assert.equal(mock.get(0).pinned, true);
  assert.equal(mock.get(1).text, "Normal 1");
  assert.equal(mock.get(2).text, "Normal 3");

  // Pin "Normal 3" (currently index 2) -> moves to index 1 (after Normal 2)
  const pinnedIdx2 = Model.togglePin(mock, 2);
  assert.equal(pinnedIdx2, 1);
  assert.equal(mock.get(0).text, "Normal 2");
  assert.equal(mock.get(1).text, "Normal 3");
  assert.equal(mock.get(2).text, "Normal 1");

  // Unpin "Normal 2" (index 0) -> moves after Normal 3 (index 1)
  const unpinnedIdx = Model.togglePin(mock, 0);
  assert.equal(unpinnedIdx, 1);
  assert.equal(mock.get(0).text, "Normal 3");
  assert.equal(mock.get(0).pinned, true);
  assert.equal(mock.get(1).text, "Normal 2");
  assert.equal(mock.get(1).pinned, false);
}

// Test 6: Reordering with Search & Pins
{
  const mock = createMockModel();
  Model.add(mock, "Pin A", "", "Work", false, true);
  Model.add(mock, "Pin B", "", "Work", false, true);
  Model.add(mock, "Item 1", "", "Work", false, false);
  Model.add(mock, "Item 2", "", "Personal", false, false);
  Model.add(mock, "Item 3", "", "Work", false, false);

  // Pin A can move down to Pin B
  assert.equal(Model.canMove(mock, 0, 1, "Work"), true);
  const target = Model.moveRelative(mock, 0, 1, "Work");
  assert.equal(target, 1);
  assert.equal(mock.get(0).text, "Pin B");
  assert.equal(mock.get(1).text, "Pin A");

  // Pin A cannot move down into unpinned items
  assert.equal(Model.canMove(mock, 1, 1, "Work"), false);

  // Item 1 (index 2) can move down to Item 3 (index 4) skipping Item 2 (Personal)
  assert.equal(Model.canMove(mock, 2, 1, "Work"), true);
  const targetUnpinned = Model.moveRelative(mock, 2, 1, "Work");
  assert.equal(targetUnpinned, 4);
  assert.equal(mock.get(4).text, "Item 1");
}
// Test 7: todoCounts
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

// Test 8: uniqueLabels
{
  const mock = createMockModel();
  Model.add(mock, "N1", "", "Alpha");
  Model.add(mock, "N2", "", "Beta");
  Model.add(mock, "N3", "", "Alpha");
  Model.add(mock, "N4", "", "");

  const labels = Model.uniqueLabels(mock);
  assert.deepEqual(labels, ["Alpha", "Beta"]);
}

// Test 9: Update and Remove
{
  const mock = createMockModel();
  Model.add(mock, "Initial", "#fff", "Tag", false, false);
  assert.equal(mock.count, 1);

  Model.update(mock, 0, "Updated text", "#000", "NewTag", true, true, true);
  assert.equal(mock.get(0).text, "Updated text");
  assert.equal(mock.get(0).color, "#000");
  assert.equal(mock.get(0).label, "NewTag");
  assert.equal(mock.get(0).isTodo, true);
  assert.equal(mock.get(0).done, true);
  assert.equal(mock.get(0).pinned, true);

  Model.remove(mock, 0);
  assert.equal(mock.count, 0);
}

console.log("All Model.js tests passed successfully! ✅");
