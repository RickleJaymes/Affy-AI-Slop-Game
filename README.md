# AFFY AI SLOP

A third-person zombie survival game made with Godot 4.8 (GDScript).
Scavenge a dead town by day, fortify, and hold out against a bigger horde every night.
Last ten nights and a helicopter can get you out. Find out what happened to your sister, if you dare.

> Work in progress — see `PROGRESS.md` for the current milestone, controls and known issues.

## Classes
Pick one before each run: **Gunner** (guns and grenades), **Bruiser** (melee and staying alive), **Mechanic** (sentry gun and
buildings) or **Drifter** (stealth and decoys). Kills, searches and survived nights give levels, levels give perks.

## Run from source
1. Install Godot **4.8 stable** (standard build, not .NET).
2. Open `project.godot` in the editor and press **F5**, or run `godot --path .` from this folder.

## Controls
WASD move · Shift sprint · C/Ctrl crouch · Space jump · LMB fire/swing · RMB aim · R reload ·
1-8 quick use · E interact/search · Tab inventory and crafting · G / V class skills · K class and perks ·
T flashlight · M map · J journal · Q (or X while aiming) swap shoulder · hold N skip the wait ·
Esc pause · F1 show controls · F11 full screen. All keys can be changed in Settings > Controls.

The game saves every morning and when you leave.

Building: craft a kit (Tab), use it from the quick bar, LMB place, R rotate, RMB cancel.
At a structure: hold F repair, hold X dismantle, E open/close a door.

## Development
- `tools/check.sh` — import, load-check every script, run the automated play tests (headless, ~3 min).
- `godot --headless --fixed-fps 60 --path . -- --zombie-bench=60` — CPU cost of a 60-zombie horde.
- `godot --headless --path . --script tools/build_test_map.gd` — regenerate the test range.
- `tools/build_town.sh` — rebuild the town after changing `tools/town/`.
- `sh tools/art/voices.sh` — redo the townspeople's voices (needs `flite` and `sox`).
- `python3 tools/art/radio.py` — speak the radio lines of the story that are missing (needs `flite` and `sox`).
- `tools/make_icons.sh` — redo the item pictures after adding an item (needs a display).
- `python3 tools/art/<script>.py` — rebuild models, textures, sounds (needs numpy, scipy, pillow, meshoptimizer, soundfile).
- `godot --path . -- --screenshots=/some/dir` — capture a screenshot tour (needs a display).
- `godot --headless --path . --script tools/generate_sounds.gd` — regenerate weapon and item sounds.

## Windows build
`tools/export_windows.sh` writes `build/windows/AFFY AI SLOP.exe`. It is portable: one file, no installer, no
extra DLLs. The script checks that and play-tests the packed data. Settings and saves are kept in
`%APPDATA%\Godot\app_userdata\AFFY AI SLOP`.
