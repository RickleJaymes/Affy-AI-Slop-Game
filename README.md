# AFFY AI SLOP

A third-person zombie survival game made with Godot 4.8 (GDScript).
Scavenge by day, fortify and hold out against the horde at dusk.

> Work in progress — see `PROGRESS.md` for the current milestone, controls and known issues.

## Run from source
1. Install Godot **4.8 stable** (standard build, not .NET).
2. Open `project.godot` in the editor and press **F5**, or run `godot --path .` from this folder.

## Controls
WASD move · Shift sprint · C/Ctrl crouch · Space jump · LMB fire/swing · RMB aim · R reload ·
1-8 quick use · E interact/search · Tab inventory and crafting · Q swap shoulder · Esc pause · F1 help

Building: craft a kit (Tab), use it from the quick bar, LMB place, R rotate, RMB cancel.
At a structure: hold F repair, hold X dismantle, E open/close a door.

## Development
- `tools/check.sh` — import, load-check every script, run the automated play tests (headless, ~15 s).
- `godot --headless --fixed-fps 60 --path . -- --zombie-bench=60` — CPU cost of a 60-zombie horde.
- `godot --headless --path . --script tools/build_test_map.gd` — regenerate the test map.
- `godot --path . -- --screenshots=/some/dir` — capture a screenshot tour (needs a display).
- `godot --headless --path . --script tools/generate_sounds.gd` — regenerate placeholder sound effects.

## Windows build
`tools/export_windows.sh` writes `build/windows/AFFY AI SLOP.exe`. It is portable: one file, no installer, no
extra DLLs. The script checks that and play-tests the packed data. Settings are kept in
`%APPDATA%\Godot\app_userdata\AFFY AI SLOP`.
