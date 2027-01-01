#!/usr/bin/env bash
# Copies of the game on one computer go through a map (COOP_MAP, without it Detour) and into the next one together (tools/coop.gd).
# Usage: [RELAY=1] [LAG=1] [LATE=1] tools/coop.sh <play|duo> [command to start the game...]
#   RELAY  through a pretend playit.gg with the join code it gives      LAG  over a bad line      LATE  a third one comes in half way
set -u
zone=$1; shift                # play or duo
here=$(cd "$(dirname "$0")" && pwd)
[ $# -gt 0 ] || set -- "${GODOT:-godot}" --path "$here/.."
T=$(mktemp -d); pids=
trap 'kill $pids 2>/dev/null; rm -rf "$T"' EXIT
relay=
if [ "${RELAY:-0}" = 1 ]; then
  relay=localhost:$((21000 + $$ % 9000)); export COOP_CODE=1
  python3 -I "$here/fake_relay.py" "${relay#*:}" "$T/code" & pids="$pids $!"
fi
if [ "${LAG:-0}" = 1 ]; then python3 -I "$here/bad_line.py" "$T/code" "$T/via" & pids="$pids $!"; fi
go() { XDG_DATA_HOME="$T/$1" timeout $((${COOP_TIME:-100} + 25)) "${@:3}" --headless -- --test=coop "$2" >"$T/$1.log" 2>&1; }
go host "host|$T/code|$zone|$relay" "$@" & h=$!
[ "${LATE:-0}" = 1 ] && { go late "late|$T/code" "$@" & l=$!; }
if [ "${LAG:-0}" = 1 ]; then for i in $(seq 100); do [ -f "$T/via" ] && break; sleep 0.2; done; export COOP_VIA="$T/via"; fi
go join "join|$T/code" "$@"; c=$?
wait $h || c=1
[ "${LATE:-0}" = 1 ] && { wait $l || c=1; }
grep -hvE "^Godot|^$|leaked|cleanup|resources still|clear \(core" "$T"/*.log | head -${L:-40}
grep -qs "SCRIPT ERROR" "$T"/*.log && c=1
exit $c
