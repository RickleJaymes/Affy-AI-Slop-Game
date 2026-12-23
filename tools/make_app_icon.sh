#!/usr/bin/env bash
# Redoes the app icon (icon.png, icon.ico) from the game's own zombie. Needs a display (xvfb) and pillow.
set -eu
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
xvfb-run -a -s "-screen 0 800x600x24" "$GODOT" --path . --audio-driver Dummy --script tools/make_app_icon.gd -- "$TMP" >/dev/null 2>&1
python3 tools/art/app_icon.py "$TMP/portrait.png" icon.png icon.ico
"$GODOT" --headless --path . --import >/dev/null 2>&1
