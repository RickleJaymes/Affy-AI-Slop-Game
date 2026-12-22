#!/bin/sh
# Rebuilds the town: paints the ground mask and map picture, imports them, then builds the scene.
cd "$(dirname "$0")/.." || exit 1
G=${GODOT:-godot}
$G --headless --path . --script tools/build_town.gd > /dev/null 2>&1
$G --headless --path . --import > /dev/null 2>&1
$G --headless --path . --script tools/build_town.gd 2>&1 | grep -v "border_size is ceiled\|generator_bake_from_source" | tail -n +3
