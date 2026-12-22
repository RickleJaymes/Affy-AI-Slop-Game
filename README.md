# DUSKHOLD

A third-person zombie survival game made with Godot 4.8 (GDScript).
Scavenge by day, fortify and hold out against the horde at dusk.

> Work in progress — see `PROGRESS.md` for the current milestone, controls and known issues.

## Run from source
1. Install Godot **4.8 stable** (standard build, not .NET).
2. Open `project.godot` in the editor and press **F5**, or run `godot --path .` from this folder.

## Controls
WASD move · Shift sprint · C/Ctrl crouch · Space jump · LMB fire/swing · RMB aim · R reload ·
1/2/3 weapons · Q swap shoulder · Esc pause · F1 help

## Development
- `tools/check.sh` — import, load-check every script, run the automated play tests (headless, ~15 s).
- `godot --headless --fixed-fps 60 --path . -- --zombie-bench=60` — CPU cost of a 60-zombie horde.
- `godot --headless --path . --script tools/build_test_map.gd` — regenerate the test map.
- `godot --path . -- --screenshots=/some/dir` — capture a screenshot tour (needs a display).
- `godot --headless --path . --script tools/generate_sounds.gd` — regenerate placeholder sound effects.

Windows build/export instructions will be added in Milestone 8.
