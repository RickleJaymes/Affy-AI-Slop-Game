#!/usr/bin/env bash
# Two copies of the game on this computer, one hosts and one joins (see tools/net_test.gd).
# With `door` there is only one, and a pretend router (tools/fake_router.py).
# With `three` somebody else is there already.
# LAG=1 puts a bad internet connection between them (tools/bad_line.py).
# `cost` measures what a friend does to the frame rate; run nothing else meanwhile.
# `relay` goes through a pretend playit.gg (tools/fake_relay.py).
# `shut-shared` and the like: routers that let nobody in, see tools/shut_test.sh.
# Usage: [LAG=1] tools/net_test.sh people|horde|world|homes|finds|plot|story|odd|three|cost|door [command to start the game...]
set -u
part=$1; shift
here=$(cd "$(dirname "$0")" && pwd)
[ $# -gt 0 ] || { cd "$here/.."; set -- "${GODOT:-godot}" --path .; }
case $part in shut-*) exec "$here/shut_test.sh" "${part#shut-}" "$@";; esac
TMP=$(mktemp -d)
host=; buddy=; line=
trap '[ -n "$host" ] && kill $host $buddy $line 2>/dev/null; rm -rf "$TMP"' EXIT
if [ "$part" = door ]; then
  fail=0
  for mode in "" lease refuse private; do
    echo "$mode" >"$TMP/router.mode"; rm -f "$TMP/router"
    python3 -I "$here/fake_router.py" "$TMP/router" $mode & host=$!
    for i in 1 2 3 4 5 6 7 8 9 10; do [ -f "$TMP/router" ] && break; sleep 0.2; done
    XDG_DATA_HOME="$TMP/a" timeout 40 "$@" --headless -- "--net-test=door:$TMP/router" >"$TMP/log" 2>&1 || fail=1
    grep -E "^  (ok|FAIL|info)|ERROR|SMOKE" "$TMP/log"
    grep -qE "SCRIPT ERROR|^  FAIL" "$TMP/log" && fail=1
    kill $host; wait $host 2>/dev/null; host=
  done
  exit $fail
fi
if [ "$part" = relay ]; then
  export NET_TEST_RELAY=localhost:$((21000 + $$ % 9000))
  python3 -I "$here/fake_relay.py" "${NET_TEST_RELAY#*:}" "$TMP/code" & line=$!
fi
[ "$part" = cost ] && export NET_TEST_COST=1
XDG_DATA_HOME="$TMP/a" timeout 170 "$@" --headless -- "--net-test=host:$TMP/code" >"$TMP/host" 2>&1 &
host=$!
if [ "$part" = three ]; then
  XDG_DATA_HOME="$TMP/c" timeout 165 "$@" --headless -- "--net-test=buddy:$TMP/code" >"$TMP/buddy" 2>&1 & buddy=$!
  for i in $(seq 60); do [ -f "$TMP/code.buddy" ] && break; sleep 0.5; done
fi
if [ "${LAG:-0}" = 1 ]; then
  export NET_TEST_VIA="$TMP/via"
  python3 -I "$here/bad_line.py" "$TMP/code" "$TMP/via" & line=$!
fi
XDG_DATA_HOME="$TMP/b" timeout 160 "$@" --headless -- "--net-test=join:$TMP/code:$part" >"$TMP/join" 2>&1
code=$?
cat "$TMP/join"
wait $host
there=$?
[ -n "$buddy" ] && { wait $buddy || there=1; echo "-- somebody else:"; cat "$TMP/buddy"; }
echo "-- the host:"
cat "$TMP/host"
[ $code -eq 0 ] && [ $there -eq 0 ] && grep -q "^  ok" "$TMP/join" && ! grep -qsE "SCRIPT ERROR|^  FAIL" "$TMP/join" "$TMP/host" "$TMP/buddy"
