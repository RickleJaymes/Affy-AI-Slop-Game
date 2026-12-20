#!/usr/bin/env bash
# Project health check: import, parse every script, run the smoke test headless.
# Usage: tools/check.sh            (needs `godot` on PATH or GODOT env var)
set -u
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
LOG=$(mktemp)
fail=0

echo "== import"
"$GODOT" --headless --path . --import >"$LOG" 2>&1

echo "== script check"
"$GODOT" --headless --path . res://tools/script_check.tscn >"$LOG" 2>&1 || fail=1
grep -E "script_check|SCRIPT FAILED" "$LOG"
if grep -qE "SCRIPT ERROR|Parse Error" "$LOG"; then grep -E -A2 "SCRIPT ERROR|Parse Error" "$LOG" | head -40; fail=1; fi

echo "== smoke test (headless run)"
timeout 120 "$GODOT" --headless --path . -- --smoke-test >"$LOG" 2>&1
code=$?
grep -E "^  (ok|FAIL)|SMOKE" "$LOG"
if grep -qE "SCRIPT ERROR|^ERROR" "$LOG"; then
  echo "Errors during run:"; grep -E -A2 "SCRIPT ERROR|^ERROR" "$LOG" | head -40; fail=1
fi
[ $code -ne 0 ] && { echo "smoke test exit code $code"; fail=1; }

rm -f "$LOG"
[ $fail -eq 0 ] && echo "ALL CHECKS PASSED" || echo "CHECKS FAILED"
exit $fail
