# NO PULSE

A third-person maze survival game for one to eight players, made with Godot 4.8 (GDScript).

Rick, Affy, BD, Big Bunny Bar, TDOG, This Old Man, Lapper and Big Moist wake up in a yard with walls too high to see over. There are five gates. Behind each one is a maze full of the dead, and in each maze a vault with a stolen clock. Scrappy went in first and left chalk marks.

This branch is a rebuild from nothing. The game that came before (4.8.0) is on `main`.

## Play
Unzip `NO-PULSE-<version>.zip` and start `NO PULSE.exe`. 64-bit Windows 10 or 11, nothing to install. How to play, keys and playing with friends: [release/README.txt](release/README.txt).

## How it works
- **A maze per zone, new every time**: The Rows, The Freight, Main Street, The Drains, The Wall. Each has its own look, light, sounds and three kinds of puzzles. Clues lie in the dead ends.
- **The Rows is the first finished zone** (5.3): a cornfield, a farmhouse nobody follows you into, a barn, a mill, a chapel, old camps and two hidden places. Corn hides you, and it hides them. Some of the dead are asleep: sneak, don't walk. When everything goes quiet, stay low.
- **The Freight is the second** (5.4): a switchyard under a crane that moves by itself, a dispatch office, a cold store, tanks that blow steam, the end of the line, and two hidden places. Steel rings when you walk on it. Steam blinds the dead, a passing train deafens them. Listen before you open a sealed box.
- **Main Street is the third** (5.6): a town square under a clock tower, Bunny's bar, the town hall, the taco truck, a church and two hidden places. Mannequins stand on a round plate; the ones without a plate are zombies. The dead still run the shops: buy from them, don't hit them. Something happens when the clocks are right.
- **The walls move** about every two and a half minutes, after a horn. Everything stays reachable.
- **Fighting is dangerous** (reworked in 5.5). Two light hits stun, the third makes them swing back. They grab, block, charge, come from several sides, and get back up unless somebody finishes them. Sneaking, bottles and running are better.
- **Always clear what to do** (5.5): the map shows the objective, and the way to the vault or the gate as soon as there is one. Puzzle rooms say what to do. Every text is short and plain.
- **Eight characters**, the same as in the game before: each with a passive and an ability of their own.
- **The dead come back** out of sight, for as long as somebody is in there.
- **The way out is the hard part**: taking the clock wakes everybody up.
- **What it is for**: scrap builds the Yard (weapons, revolver, kitchen, watchtower, bunks), skill points buy skills (five for everybody, three of one's own), and every cleared maze can be done again, harder, for medals, bonus goals and chalk messages. Four endings.

## Work on it
| | |
|---|---|
| `src/world` | mazes: plan, looks, walls, the Yard, what lives there |
| `src/puzzles` | the fifteen puzzles: rules in `riddles.gd`, models in `puzzle.gd` |
| `src/actors` | player, camera, animation, the dead |
| `src/net` | connecting (kept from the old game) and keeping everybody's world the same |
| `src/art` | every model, built from code |
| `src/ui`, `src/story` | screen, menus, all texts |
| `docs/PLAN.md` | the plan this was built from |

```
godot --path .                                                    # play
godot --headless --path . -s tools/plan_test.gd                   # mazes connected, puzzles solvable
godot --headless --path . res://tools/reach_test.tscn -- 2        # everything in zone 2 can be walked to
godot --headless --fixed-fps 60 --path . -- --test=feature_test   # every single thing once
godot --headless --fixed-fps 60 --path . -- --test=campaign 0     # a bot plays zone 0 from gate to gate
RELAY=1 LATE=1 tools/coop.sh 0                                    # three copies play together through a pretend relay
tools/export_windows.sh                                           # the .exe and the zip, tested
```

Licences of everything that isn't code: [ASSETS_LICENSES.md](ASSETS_LICENSES.md).
