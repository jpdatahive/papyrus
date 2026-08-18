# Papyrus

Sticky-note style quick notes for the [Omarchy Quattro](https://omarchy.org/) bar.

## Screenshots

| Notes tab | Open note | Settings tab |
| --- | --- | --- |
| ![Notes tab](docs/screenshots/notes-tab.png) | ![Open note](docs/screenshots/note-detail.png) | ![Settings tab](docs/screenshots/settings-tab.png) |

## Dependencies

- [Omarchy Quattro](https://omarchy.org/) (provides Quickshell and the `qs.*` shell modules)

## Install

```sh
omarchy plugin add https://github.com/jpdatahive/papyrus.git --enable
```

## Update

```sh
omarchy plugin update sisyphus.papyrus
```

## Usage

Click the notes button (🗒️) in the bar to open or close the panel. The button shows the current note count. Press Escape to close the panel.

**Notes tab**

- Type a note, optionally add a label, pick a color, then press Enter or click **Add**.
- Choose from five sticky colors or "no color", which uses the default Omarchy appearance.
- Reorder notes directly on cards using the move buttons (`‹`/`›` in grid, `▲`/`▼` in list).
- Click a note card to open it: edit the text, label, and color, reorder, or delete the note.
- Press Escape inside an open note to save and go back to the list.

**Settings tab**

- **Tilt**: enable or disable the slight rotation of note cards.
- **Default note color**: the color applied to new notes.
- **Layout**: switch between grid (two columns) and list.

> Notes and preferences are stored on disk at `~/.local/state/omarchy/papyrus-notes.json` and survive shell restarts.

## Configure

```sh
omarchy bar move sisyphus.papyrus --section right
```

The widget is placed in the right section of the bar by default.

## Remove

```sh
omarchy plugin remove sisyphus.papyrus
```

## License

MIT — see [LICENSE](LICENSE).
