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
run people_data -- --character-test=data &
run people_one -- --character-test=one &
run people_two -- --character-test=two &
run weapons_guns -- --weapon-test=guns &
run specials -- --zombie-test=special &
wait
run people_three -- --character-test=three &
run people_four -- --character-test=four &
run weapons_gear -- --weapon-test=gear &
run stealth -- --stealth-test &
run town_map -- --town-test=map &
wait
run town_walk -- --town-test=walk &
run town_night -- --town-test=night &
run town_haunts -- --town-test=haunts &
run town_life -- --town-test=life &
wait
run town_spawns -- --town-test=spawns &
run story_open -- --story-test=open &
run story_leave -- --story-test=leave &
run story_words -- --story-test=words &
wait
run story_night -- --story-test=night &
run story_odd -- --story-test=odd &
run story_seals -- --story-test=seals &
run menu_flow -- --menu-test=flow &
wait
run menu_state -- --menu-test=state &
run menu_death -- --menu-test=death &
run menu_keys -- --menu-test=keys &
run power -- --power-test &
run town_cars -- --town-test=cars &
wait
run stairs_build -- --stairs-test=build &
run stairs_zombies -- --stairs-test=zombies &
run hands -- --weapon-test=hands &
run menu_measure -- --menu-test=measure &
wait
run town_routes -- --town-test=routes &
run camera -- --camera-test &
run town_ladders -- --town-test=ladders &
run town_ways -- --town-test=ways &
wait
run fight_one -- --fight-test=1 &
run fight_two -- --fight-test=2 &
run fight_three -- --fight-test=3 &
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
together story &
together odd &
wait
together shut-shared &
together relay &
wait
together shut-sloppy &
together shut-shifty &
together shut-open &
wait
together cost &
wait

# Two copies share this computer: the second one takes the next port. And there is no router here.
# Two instances per game with friends are left over when the program ends (known since 4.0, cause not found, nothing that grows while playing).
# When a host closes the game, the engine tells friends about each other who have already gone.
expected="Couldn't create an ENet host|Unable to send packet on channel 0, max channels: 0|Couldn't find any UPNPDevices|Couldn't (add|delete) port mapping|RID allocations of type 'N17RendererSceneCull8InstanceE' were leaked"
for name in scripts movement_combat zombies survival building stairs_build stairs_zombies people_data people_one people_two people_three people_four stealth weapons_guns specials weapons_gear hands camera town_map town_walk town_routes town_night town_haunts town_life town_spawns town_ladders town_ways fight_one fight_two fight_three story_open story_leave story_words story_night story_odd story_seals menu_flow menu_state menu_death menu_keys menu_measure power town_cars net_people net_horde net_world net_plot net_three net_cost net_door net_homes net_finds net_story net_odd net_relay net_shut-shared net_shut-sloppy net_shut-shifty net_shut-open; do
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
