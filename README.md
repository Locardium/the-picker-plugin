# The Picker Plugin

A grandMA2 plugin that builds a **color picker** for a lighting console: a Layout view with one row of color buttons per fixture group, an **ALL** row, and fade-time buttons. You design it in a setup wizard that opens in your browser; the plugin then builds every object in the show.

Version 1.1.0. **Download:** see [Releases](https://github.com/Locardium/the-picker-plugin/releases), or take `dist/the-picker-plugin.lua` and `dist/the-picker-plugin.xml` from this repository. See the [changelog](CHANGELOG.md) for what is new.

![Colors step of the setup wizard](docs/screenshots/03-colors.png)

Everything is local. The wizard is a single HTML file the plugin writes next to your show, with no server, no external resources and no internet connection.

## Features

- **Create** a new picker from your groups (up to 8 rows) and up to 24 color columns.
- **Edit** a picker built by this plugin: change colors, sources, fade times and spacing, **add or remove groups**, or **move its executors** to a new first executor.
- **Repair** an existing picker's links and layout while keeping its cues.
- **Check & fix** a picker: see which of its objects were changed by hand and accept, recreate or keep each one apart.
- **Delete** a picker. Only objects the plugin created, and can verify unchanged, are removed.
- Three color sources per row: automatic **RGB**, **Color presets** from the show (wheels and mixed fixtures), or a **wheel value** percentage, filled in from the fixture's own color wheel when its profile names the slots.
- Fade-time buttons (up to 12 times, 0-60 s) that time **only the colors** (the picker's own Goto fade) or the **whole show** (the Exec Time master), and adjustable button spacing. Any group can be set to **always change instantly**, for color wheels.
- Live preview of the final layout, drag-and-drop ordering, per-color editor, and a draft saved in the browser.
- Native grandMA2 progress bar while it builds.

## Requirements

- grandMA2 onPC **3.9.63** (the version it was tested on).
- Windows if you want the plugin to open the page for you. Otherwise it shows the file path to open by hand in Chrome or Edge.
- To build from source: Python 3.

## Install

1. Copy `dist/the-picker-plugin.lua` and `dist/the-picker-plugin.xml` into your grandMA2 `plugins` folder (for onPC, `C:/ProgramData/MA Lighting Technologies/grandma/gma2_V_3.9.63/plugins/`).
2. In the console, import `the-picker-plugin.xml` into the **Plugin pool**.
3. Run the plugin.

Copying new files does not reload a plugin: import the XML again after updating.

## Use

1. **Run the plugin.** It explains what will happen; press **OK** and it reads your groups and Color presets and opens the wizard in your browser.
2. **Destination.** Choose Create, Edit, Repair, Check & fix or Delete and the first executor. Repair, Check & fix and Delete skip the editing steps: a picker with a saved definition goes straight to Review, and one without it only asks for its original executor and groups.

   ![Destination](docs/screenshots/01-destination.png)

3. **Groups.** Pick the groups and their row order.

   ![Groups](docs/screenshots/02-groups.png)

4. **Colors.** For each group choose the color source, then select a card to assign a preset or wheel value, edit the color, or apply the group's setup to every group.
5. **Layout.** Choose what the fade buttons control, the fade times and the spacing. *Only colors* changes the fade of the picker's color changes and nothing else. *Whole show* sets the Exec Time master (`SpecialMaster 2.3`), so every executor (positions, sequences, colors) uses that time.

   ![Layout](docs/screenshots/04-layout.png)

6. **Review & Save.** Check the summary and warnings, then press **Generate Color Picker**. The browser downloads a small JSON file.

   ![Review](docs/screenshots/05-review.png)

7. **Go back to grandMA2.** The plugin finds the file by itself in a few seconds (in your Downloads folder, or `importexport`), validates it strictly, asks for a final confirmation and builds the picker.
8. Open the generated Layout and test it.

While the page is open the plugin waits in the background, so you can keep using and saving the show. After 5 minutes without saving it asks whether you are still there: **OK** keeps waiting, **Cancel** closes the session. To cancel or reopen the page earlier, run the plugin again. Loading another show ends the session. Groups and presets created after the page opened do not appear in it; cancel and run the plugin again to see them.

If your browser saves to another folder, run the plugin twice while it waits: the second time it asks for that folder.

## Safety notes

- **Building clears the programmer.** Save your show first.
- The plugin only creates objects in slots 5000-9999 so it stays away from everyday programming.
- **Delete** (and removing groups in Edit) only touches objects listed in the picker's ownership record, each re-checked against what the plugin originally created. Pressing the picker's buttons or saving the show under another name does not count as a change. If anything else was changed or replaced, the plugin lists it and lets you decide object by object; nothing is deleted until every difference is settled. Groups, fixtures, presets and pages are always kept.

  ![Delete review](docs/screenshots/06-delete-review.png)

- The ownership record is kept in `importexport` and also inside the show, in one macro per picker named `Picker <layout> data - keep`, so another computer only needs the show. Pressing that macro does nothing; do not delete or edit it, and leave it in slots 5000-9999. **Delete** removes it with the picker. The first run there takes about ten seconds longer while the data is read. For a picker made with an older version, run this version once on the computer that created it and save the show. If the copy in the show is incomplete, it is not used and nothing is deleted.
- Use the layout buttons, not the executors: they are what lights up the active color. If two people press the picker at the same instant from two stations, MA2 can reject one button update; the color still changes and the next press on that row corrects the button.
- A picker made with a newer version of the plugin that this one cannot handle safely is not listed. The page and the log name the version it needs; update the plugin to use it.
- Pickers that were not created by this plugin can be repaired but not edited or deleted automatically.
- The configuration file is treated as data and never executed.
- Errors and decisions are kept in `importexport/the-picker-plugin.log`, on the PC that runs the plugin. It includes the show name, the host name and the names of your groups, so read it before sharing it. At 1 MB it is renamed to `the-picker-plugin-old.log` and a new one starts.

## How it is built

```text
src/
  picker.lua        entry point template; build.py fills in shared/ and modules/
  build.py          bundles everything into dist/the-picker-plugin.lua
  version.txt       the one place the version lives
  shared/           base code used by several modules
  modules/          one responsibility per file, discovered automatically
  web/              the setup wizard (plain HTML, CSS and JavaScript)
    ui/             shared pieces
    steps/          one file per wizard step, discovered automatically
```

- Lua modules in `src/modules/` return `{order=N, install=function(panel) ... end}`. Dropping a file in is enough; the build checks the contract and order numbers.
- Wizard steps in `src/web/steps/` start with `// order: N` and call `registerStep({...})`.
- The wizard keeps all of its state in one object, so the page can be rebuilt step by step without losing input.

## Compatibility between versions

Each picker saves the minimum plugin version it needs, worked out from the features it uses. An older plugin leaves such a picker alone and asks to update. This works from v1.1.0 on: v1.0.0 does not read that version, so do not use it on pickers made with a later one.

Check every new feature against `src/shared/compatibility.lua` before releasing it:

1. Does it change what a picker saves in the show (macro Info, objects, ownership record)? If not, nothing to do.
2. Could the previous version edit, repair, check and delete a picker that uses it without misreading or losing anything? If so, nothing to do.
3. Otherwise add an entry with the version that introduces it and a `usedBy` test, so only the pickers that use the feature need the update.
4. If every new picker is affected, raise `since` in the first entry, *Picker format*.

New versions must keep opening pickers from older ones. The place where the version is saved (` REQ=x.y.z` in the Info of the row macros) must never change. The build fails if an entry asks for a version newer than `src/version.txt`.

## Build

```powershell
python src/build.py
```

This writes `dist/the-picker-plugin.lua` and `dist/the-picker-plugin.xml`. Do not edit `dist/` by hand.

To work on the wizard without grandMA2:

```powershell
python src/build.py --preview src/web/_session.json
```

This also writes `dev/preview.html`, the wizard filled with sample data. Open it in a browser. A URL hash picks a screen, for example `dev/preview.html#step=colors&mode=edit&group=2`.

## Credits

The image and layout XML structure follows Florian ANAYA's ColorPicker v12: <https://github.com/FlorianANAYA/GrandMA2-help/tree/master/ColorPicker>.

## License

The Picker Plugin is released under the MIT license with the Commons Clause (see [LICENSE](LICENSE)). You may use it for free, including at paid shows and productions, and you may modify and redistribute it. You may not sell the plugin, or a product or service whose value derives entirely or substantially from it.

Because of the Commons Clause this is source-available software, not OSI-approved open source.
