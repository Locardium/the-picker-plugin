# Changelog

All notable changes to this project are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses [Semantic Versioning](https://semver.org/).

## [1.1.0] - 2026-12-26

After updating, run the plugin once on the computer that created your pickers, run **Repair** on each of them and save the show. Do not use v1.0.0 on pickers made or edited with this version.

### Added
- **Check & fix**: compares every object of a picker with what the plugin created and lists what changed (edited cues, moved buttons, edited macros, missing objects). For each one you choose to accept the change, recreate it or keep it apart from the picker. Edit, Repair and Delete offer the same review when they find differences.
- **Color wheel detection**: the wizard reads the fixture types of each group and suggests the wheel percentage of every color, by slot name and color. New rows of wheel-only fixtures start filled in; *Detect from fixture* does it for any other row, and a *Wheel slot* list picks a slot by name. Every value stays editable.
- **Color change time** per group: *Follow fade buttons* or *Always instant*, for fixtures with a color wheel. Rows using a wheel value start as instant; existing pickers keep following the buttons until changed in Edit.
- Layout option for what the fade buttons control: **Only colors** (the picker's Goto fade, as before) or **Whole show** (the Exec Time master, `SpecialMaster 2.3`, which times every executor). Pickers built before this option keep Only colors.
- When the remembered settings come from another show, or from this one before Save As, the wizard asks whether to **continue with them** or **start from scratch**. Pickers already in the show are kept either way.
- **Pickers travel with the show**: the ownership record is also kept inside the show (compressed, in one macro per picker named `Picker <layout> data - keep`), so Delete, Check & fix and removing groups work on another computer without copying files. Existing pickers are copied into the show the first time the plugin runs on the computer that has their file; save the show afterwards.
- Edit is no longer blocked when the show variable with the color time did not load on this computer; opening the plugin restores it.
- **Minimum version per picker**: each picker saves the oldest plugin version that can handle it. From this version on, the plugin leaves alone a picker that needs a newer one and tells you to update.
- **Log file**: every session, error and decision is written to `importexport/the-picker-plugin.log` on the PC that runs the plugin.

### Changed
- Running the plugin first explains what will happen and opens the setup page only after OK.
- The plugin no longer blocks grandMA2 while the setup page is open: it waits in the background and finds the saved file by itself, with no OK to press. After 5 minutes without saving it asks whether to keep waiting. Running it again reopens the page or cancels.
- Edit and Repair compare the picker's objects before the final confirmation instead of after it.
- Layout buttons light up from the picker's macros instead of from the cues, which avoids most `MULTIUSER ACCESS CONFLICT` errors when a second station uses the picker. Run Repair once on existing pickers. Calling a picker cue directly from its executor changes the color but no longer updates the layout button.
- Objects that do not match no longer block Delete or group removal for good: the plugin lists them (up to 8) and offers to review them. Cancelling the review of a Delete still deletes nothing.

### Fixed
- Using a picker no longer blocks Delete or removing groups in Edit. Pressing a color or time button changes the state images, and the ownership check took that for a modified object.
- Delete and group removal keep working after the show is saved under another name, and no longer depend on MA2 object handles staying the same after a reload.

## [1.0.0] - 2026-11-30

First public release.

### Added
- Setup wizard that opens in the browser: Destination, Groups, Colors, Layout and Review & Save, with a live layout preview, a color inspector and a saved draft. It is a single local HTML file with no server and no external resources.
- **Create** a picker from up to 8 groups and up to 24 color columns, with RGB, Color preset or wheel-value sources per row.
- **Edit** pickers built by the plugin: change colors, sources, fade times and spacing, add or remove groups, and move the picker's executors to a new first executor.
- **Repair** an existing picker's links and layout while keeping its cues, enabled colors and fade times. A picker with a saved definition goes straight from Destination to Review; an older one without it asks for its original first executor and groups.
- **Delete** a picker. Only objects listed in the picker's ownership record, and still unchanged, are removed. Removing groups in Edit follows the same rule.
- Fade-time buttons (default 0, 0.25, 0.5, 1, 5 and 10 seconds; a new picker starts at 0 s) and adjustable button spacing.
- Warnings and confirmations before destructive actions (Delete, and Edit when groups are added or removed).
- The page notices when grandMA2 ends the session (OK, Cancel or plugin stop) and shows a blocking "Session ended" notice, so a stale browser tab cannot be used by mistake.
- Native grandMA2 progress bar while building, verifying and deleting.
- Plugin version and source repository shown in the plugin, the Lua header and the wizard.

### Changed
- The project is named The Picker Plugin (previously "Color Picker Web"). Files are now `the-picker-plugin.lua` and `the-picker-plugin.xml`, and internal names use the `TPP` prefix (`TPPS_*` user variables, `TPPW_*` show variables, `TPPW3` picker metadata, `the-picker-plugin-owned-*.dat` ownership records).
- Pickers created by older versions are not read by the new metadata: they can still be repaired as pickers without metadata, but cannot be edited or deleted automatically, and older user settings return to their defaults.

### Fixed
- Ownership verification now accepts MA2 sequence and executor exports, which add several `xml-stylesheet` lines.
- Temporary audit and import XML files are removed after use, including after a failed import.

### License
- MIT with the Commons Clause. See `LICENSE`.
