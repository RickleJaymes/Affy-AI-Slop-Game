#!/usr/bin/env bash
# Exports the game as one portable .exe, checks that it is self-contained, plays the packed game with the matching Linux engine,
# and only then zips it with release/README.txt. Needs godot 4.8 with export templates, python3 (pip install deflate zstandard is optional).
set -eu
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
VERSION="$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)"
ZIP="build/NO-PULSE-$VERSION.zip"
EXE="$PWD/build/windows/NO PULSE.exe"
mkdir -p build/windows
touch build/.gdignore
rm -f "$EXE" "$ZIP"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release Windows "$EXE" >build/export.log 2>&1 || { cat build/export.log; exit 1; }
python3 -I tools/check_portable.py "$EXE" icon.ico
LINUX="$HOME/.local/share/godot/export_templates/$("$GODOT" --version | cut -d. -f1-2).stable/linux_release.x86_64"
if [ -f "$LINUX" ]; then
  T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
  cp "$LINUX" "$T/game"; chmod +x "$T/game"; ln -s "$EXE" "$T/game.pck"
  ( cd "$T" && XDG_DATA_HOME="$T/a" timeout 110 ./game --headless --fixed-fps 60 -- --test=feature_test >features.log 2>&1 ) || true
  grep -E "FAIL|FEATURES|SCRIPT ERROR" "$T/features.log" || true
  grep -q "FEATURES PASSED" "$T/features.log" || { echo "the packed game fails its test"; exit 1; }
else
  echo "no Linux template: the packed data wasn't played"
fi
python3 -I tools/make_zip.py "$ZIP" "NO PULSE" "$EXE" release/README.txt
