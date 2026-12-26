#!/bin/sh
# Rebuilds the town: paints the ground mask and map picture, imports them, then builds the scene.
cd "$(dirname "$0")/.." || exit 1
G="timeout -k 5 60 ${GODOT:-godot}"
quiet() { grep -v "border_size is ceiled\|generator_bake_from_source" | tail -n +3; }
first=$($G --headless --path . --script tools/build_town.gd 2>&1)
case $first in *"SCRIPT ERROR"*) echo "$first" | quiet; exit 1;; esac
$G --headless --path . --import > /dev/null 2>&1
$G --headless --path . --script tools/build_town.gd 2>&1 | quiet
