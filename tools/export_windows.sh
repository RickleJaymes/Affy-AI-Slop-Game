#!/usr/bin/env bash
# Exports the game as one portable .exe, checks that it really is self-contained and that the packed game
# passes the play tests, and only then puts it in a zip together with release/README.txt.
# Usage: [SMALL=1] tools/export_windows.sh     (needs `godot` and its export templates installed,
#        git, g++ and `pip install zstandard deflate`). The zip is named after the version in project.godot.
set -eu
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
OUT="build/windows"
VERSION="$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)"
ZIP="build/AFFY-AI-SLOP-$VERSION.zip"
EXE="$OUT/AFFY AI SLOP.exe"
mkdir -p "$OUT"
rm -f "$EXE"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
# What gets exported is a copy. Normally in full quality; with SMALL=1 its textures and models take less space
# (see tools/squeeze.py) and the zip has to stay below 100 MB.
rm -rf build/stage
mkdir -p build/stage
touch build/.gdignore          # or Godot finds a second project in here
tar cf - --exclude=./.git --exclude=./build . | tar xf - -C build/stage
if [ "${SMALL:-0}" = 1 ]; then
  export ZIP_LIMIT=100e6
  bash tools/get_basisu.sh build/basisu
  python3 tools/squeeze.py build/stage build/squeeze build/basisu
fi
"$GODOT" --headless --path build/stage --export-release Windows "$PWD/$EXE" >"$OUT/../export.log" 2>&1 \
  || { cat "$OUT/../export.log"; exit 1; }
python3 -I tools/check_portable.py "$EXE" icon.ico

make_zip() {
  python3 -I tools/make_zip.py "$ZIP" "AFFY AI SLOP" "$EXE" release/README.txt
}
rm -f "$ZIP"

# Play-test the data inside the .exe with the matching Linux engine, which finds a .pck of its own name.
# (The Windows program itself can only be tried on Windows.)
LINUX="$HOME/.local/share/godot/export_templates/$("$GODOT" --version | cut -d. -f1-2).stable/linux_release.x86_64"
if [ ! -f "$LINUX" ]; then
  echo "no Linux template installed: skipped the play tests on the packed data"
  make_zip
  exit 0
fi
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cp "$LINUX" "$TMP/game" && chmod +x "$TMP/game"
TESTS="smoke-test zombie-test loot-test build-test stealth-test stairs-test=build stairs-test=zombies zombie-test=special character-test=data character-test=one character-test=two character-test=three character-test=four town-test=map town-test=walk town-test=routes town-test=night town-test=haunts town-test=life town-test=spawns menu-test menu-test=measure story-test=open story-test=leave story-test=words story-test=night story-test=odd story-test=seals weapon-test camera-test power-test loop-test town-test=cars town-test=ladders town-test=ways fight-test=1 fight-test=2 fight-test=3"
ln -s "$PWD/$EXE" "$TMP/game.pck"
n=0
for t in $TESTS; do
  ( cd "$TMP" && timeout 240 ./game --headless --fixed-fps 60 -- "--$t" >"$t.log" 2>&1 && echo 0 >"$t.code" || echo "$?" >"$t.code" ) &
  n=$((n + 1)); [ $((n % 4)) = 0 ] && wait
done
wait
for pair in "people horde" "world plot" "three homes" "finds shut-shared" "story odd" cost; do
  for t in $pair; do
    ( bash "$PWD/tools/net_test.sh" "$t" "$TMP/game" >"$TMP/net=$t.log" 2>&1 && echo 0 >"$TMP/net=$t.code" || echo "$?" >"$TMP/net=$t.code" ) &
    TESTS="$TESTS net=$t"
  done
  wait
done
failed=0
for t in $TESTS; do
  code="$(cat "$TMP/$t.code")"
  echo "packed $t: exit $code, $(grep -c '^  ok' "$TMP/$t.log") checks ok"
  grep -q '^  ok' "$TMP/$t.log" || { failed=1; echo "  FAIL nothing was tested: is that still its name?"; }
  if [ "$code" != 0 ] || grep -qE "SCRIPT ERROR|^  FAIL" "$TMP/$t.log"; then
    failed=1; grep -E "SCRIPT ERROR|^ERROR|^  FAIL" "$TMP/$t.log" | head -10
  fi
done
[ "$failed" = 0 ] && make_zip
exit $failed
