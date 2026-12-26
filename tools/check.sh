#!/usr/bin/env bash
# Project health check: import, then load every script and run the play tests (in parallel).
# Usage: tools/check.sh            (needs `godot` on PATH or GODOT env var)
set -u
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
LOGS=$(mktemp -d)
fail=0

"$GODOT" --headless --path . --import >"$LOGS/import" 2>&1

run() { # name, args...
  local name=$1; shift
  timeout 240 "$GODOT" --headless --fixed-fps 60 --path . "$@" >"$LOGS/$name" 2>&1
  echo $? >"$LOGS/$name.code"
}
run scripts res://tools/script_check.tscn &
run movement_combat -- --smoke-test &
run zombies -- --zombie-test &
run survival -- --loot-test &
run building -- --build-test &
wait
run people_guns -- --character-test=guns &
run people_build -- --character-test=build &
run people_sneak -- --character-test=sneak &
run weapons_guns -- --weapon-test=guns &
run specials -- --zombie-test=special &
wait
run people_extra -- --character-test=extra &
run people_new -- --character-test=new &
run people_legends -- --character-test=legends &
run weapons_gear -- --weapon-test=gear &
run town_map -- --town-test=map &
run town_walk -- --town-test=walk &
run town_night -- --town-test=night &
wait
run town_haunts -- --town-test=haunts &
run town_life -- --town-test=life &
run town_spawns -- --town-test=spawns &
run story_people -- --story-test=people &
run story_jobs -- --story-test=jobs &
run story_tale -- --story-test=tale &
wait
run story_escape -- --story-test=escape &
run story_favours -- --story-test=favours &
run story_voices -- --story-test=voices &
run menu_flow -- --menu-test=flow &
run people_lapper -- --character-test=lapper &
wait
run menu_state -- --menu-test=state &
run menu_death -- --menu-test=death &
run menu_keys -- --menu-test=keys &
run cars_drive -- --car-test=drive &
run cars_power -- --car-test=power &
run cars_town -- --motor-test &
wait
run story_cafe -- --story-test=cafe &
run story_bbq -- --story-test=bbq &
run play_night -- --character=moist --play-test=1:50 &
wait
run stairs_build -- --stairs-test=build &
run stairs_zombies -- --stairs-test=zombies &
run town_routes -- --town-test=routes &
run hands -- --weapon-test=hands &
run camera -- --camera-test &
wait
together() { # part: two copies of the game play with each other
  tools/net_test.sh "$1" "$GODOT" --path . >"$LOGS/net_$1" 2>&1
  echo $? >"$LOGS/net_$1.code"
}
together people &
LAG=1 together horde &
wait
together world &
LAG=1 together plot &
together three &
together homes &
wait
together door &
together finds &
wait
together shut-shared &
together relay &
together shut-sloppy &
together shut-shifty &
together shut-open &
wait
together cost &
wait

# Two copies share this computer: the second one takes the next port. And there is no router here.
# When a host closes the game, the engine tells friends about each other who have already gone.
expected="Couldn't create an ENet host|Unable to send packet on channel 0, max channels: 0|Couldn't find any UPNPDevices|Couldn't (add|delete) port mapping"
for name in scripts movement_combat zombies survival building stairs_build stairs_zombies people_guns people_build people_sneak people_extra people_new people_lapper people_legends weapons_guns specials weapons_gear hands camera town_map town_walk town_routes town_night town_haunts town_life town_spawns story_people story_jobs story_escape story_tale story_favours story_voices story_cafe story_bbq play_night menu_flow menu_state menu_death menu_keys cars_drive cars_power cars_town net_people net_horde net_world net_plot net_three net_cost net_door net_homes net_finds net_relay net_shut-shared net_shut-sloppy net_shut-shifty net_shut-open; do
  echo "== $name"
  grep -E "^  (ok|FAIL|info)|SMOKE|script_check|SCRIPT FAILED" "$LOGS/$name"
  if grep -qE "SCRIPT ERROR|Parse Error|^ERROR" <(grep -vE "$expected" "$LOGS/$name"); then
    grep -E -A3 "SCRIPT ERROR|Parse Error|^ERROR" "$LOGS/$name" | head -30; fail=1
  fi
  code=$(cat "$LOGS/$name.code")
  [ "$code" -ne 0 ] && { echo "$name: exit code $code"; fail=1; }
done

rm -rf "$LOGS"
[ $fail -eq 0 ] && echo "ALL CHECKS PASSED" || echo "CHECKS FAILED"
exit $fail
