# NO PULSE

A third-person co-op campaign zombie shooter for one to eight players, made with Godot 4.8 (GDScript).

This Old Man got bitten holding a door for the others, and he is turning slowly. Rick, Affy, Big Moist, BD, Big Bunny Bar, TDOG and Lapper go looking for a cure. Gob runs the campaign board.

**State:** campaign 1, "Closed for Business", is built: Detour, Main Street, Aisle Nine and The Clinic, with perks, gun parts, upgrades, challenges and a clinic in the Yard. Campaigns 2 to 4, run modifiers and horde survival aren't. The plan is in [docs/CAMPAIGN_PLAN.md](docs/CAMPAIGN_PLAN.md). The maze game (5.6.0) is on the branch `maze-rebuild`, the open-town shooter (4.8.0) on `main`.

## Play
Unzip `NO-PULSE-<version>.zip` and start `NO PULSE.exe`. 64-bit Windows 10 or 11, nothing to install. How to play, keys and playing with friends: [release/README.txt](release/README.txt).

## How it works
- **The Director** (`src/core/director.gd`) watches how stressed each player is and runs BUILD UP, PEAK, FADE, RELAX. Every number is in `src/core/director.cfg`, with a part per difficulty. F3 shows it at work.
- **Zombies** sprint, climb, vault and break things down. They come from places nobody can see. Six special ones, two bosses.
- **Ten guns, five sidearms**, four medical items, five gadgets, three loadouts per character.
- **Seven characters** with an ability, a passive and something for the team. Computer teammates fill up to four.
- **Ten levels per character**, a choice of two perks at each. Scrap buys gun parts, better gadgets and medicine, and things for the Yard (`src/core/growth.gd`).
- **Every run differs**: open routes, blocked doors, items, where the fuel and the generator are, who waits on the way.

## Work on it
| | |
|---|---|
| `src/core` | the world and its rules, Director, guns, saves, settings, sound |
| `src/level` | the walking mesh, tools to build maps, the Yard, the four maps of campaign 1 |
| `src/actors` | player, camera, zombies, special ones, computer players |
| `src/net` | connecting and keeping everybody's world the same |
| `src/art` | every model, built from code |
| `src/ui`, `src/story` | screen, menus, what they say |

```
godot --path .                                                                         # play
godot --headless --fixed-fps 60 --path . res://tools/feature_test.tscn                 # every single thing once (part=guns for one part)
godot --headless --fixed-fps 60 --path . res://tools/play.tscn -- map=detour skill=0.9 # bots play the map and check the Director's breaks
LATE=1 RELAY=1 tools/coop.sh play                                                      # three copies play it together through a pretend relay
LAG=1 tools/coop.sh duo                                                                # two copies: downs, rescues, items, reconnecting, over a bad line
tools/export_windows.sh                                                                # the .exe and the zip, tested
```

Licences of everything that isn't code: [ASSETS_LICENSES.md](ASSETS_LICENSES.md).
