#!/usr/bin/env bash
# Renders the inventory pictures of all items into assets/ui/icons/ and imports them.
set -eu
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
xvfb-run -a -s "-screen 0 800x600x24" "$GODOT" --path . --audio-driver Dummy --script tools/make_icons.gd 2>&1 | grep -v "^Vulkan\|^Godot\|^$" || true
"$GODOT" --headless --path . --import >/dev/null 2>&1
