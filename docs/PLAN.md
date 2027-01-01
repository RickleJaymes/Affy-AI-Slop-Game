# NO PULSE, rebuilt: the plan

Everything of the old game stays on `main`. This branch starts from an empty folder. Kept: the connection layer (join codes, playit.gg relay,
router, local network), the settings and key files, our own sound effects and songs. Everything else is new.

## Story
Day 48. A truck yard in the middle of a wall nobody saw go up. Behind each gate lies a maze, and each maze is **stuck on its own hour**.
Rick, Affy, Gob and Moist wake up with 48 tally marks and no memory of making them. Scrappy went in first, on day one, with a pocket full of chalk.
His marks are all over the mazes. What came back is in the sack on Affy's shoulder, and Affy doesn't discuss the sack.
Somebody without a face keeps writing to them (**???**): four hours were taken out of the day, put them back and the wall opens.
Sheriff Dukes is down in the water under it all, and he wants the bones. The end leaves the crew a choice about the sack. What is in it is never said.

| Zone | Stuck at | Looks like | Puzzles (new answers every shift) | Landmark over the walls |
|---|---|---|---|---|
| 1 The Rows | 4:00 PM, gold | overgrown farm: hedges, corn, pines | scarecrows to turn, bells to ring in order, feed to weigh | windmill, silo, bell post |
| 2 The Freight | 9:00 PM, dusk | walls of stacked containers | breaker lamps, pressure valves, a manifest and a keypad | crane, tank, signal mast |
| 3 Main Street | 6:00 AM, mist | shop fronts, cars, wires | stopped clocks, a taco order, portraits of the founders | clock tower, taco sign, church |
| 4 The Drains | midnight | flooded concrete, pipes, lamps | sluices, a beam and mirrors, chalk symbols | light shafts |
| 5 The Wall | the hour that is left | concrete, scaffolds, searchlights | the four hours, then the climb with Dukes behind | the wall itself |

## Loop
Yard, pick a gate → sneak, map, find clues, solve three puzzles in any order → they open the vault → the hour → back in the Yard, spend, talk, next gate.
- The maze **shifts**: a horn, and some walls sink while others rise. The way stays open somewhere, always.
- The dead come back out of sight after a while. Nothing stays safe.
- Dying costs half the scrap you carry and the walk back, never a solved puzzle.
- Once cleared, a zone can be run again with new walls, new answers, a harder shift, and three medals to beat.

## Progression
- **Scrap** (found, shared at the bench) builds the Yard up: weapons, taco truck, watchtower, bunks. One can see it grow.
- **Nerve** (one per puzzle, per vault, per five chalk marks) buys traits for your own character.
- Each of the four plays differently: one passive, one ability.

## The dead
Slow. One is a real fight, two are a bad idea, three are a reason to leave.
Dummies just walk. Don't-Knows haven't noticed they're dead and leave you alone until you make them notice. Pretenders stand still and only move while nobody looks.
Warm ones have fed: tougher, quicker, and they hear better. Dukes can't be killed.

## Words on the screen (since 5.5)
Short and plain: one thought to a sentence, and the word everybody would use. The code still has the older names.

| On the screen | In the code |
|---|---|
| clock (stolen) | `hour` |
| skill points, skills | `nerve`, `traits` |
| bonus goal | `dare` |
| checkpoint | `lanterns` |
| walls move | `shift` |
| stealth kill | `quiet` |

`World.objective()` says what to do next; the map, the marker and the notebook all ask it. `Riddles.TASKS`, `progress`, `now` and `color` say what the screen shows about a puzzle.

## Fighting (since 5.5)
- Each one remembers light hits in a row (`grit`). Two stun, the third makes it swing back, and light hits can't stop that swing (`mad`).
- Killed with a light hit or a shove it only goes to the floor (`FLOOR`), once. Finish it, or it gets up with 40 % health.
- `GRAB`, then `GRIP`: 10 health a second until somebody tears loose or a friend hits it. Whoever is grabbed judges it on their own computer (`player._check_blows`), the host decides (`caught`, `broke`).
- Pretenders block light hits from the front. Warm ones charge (`CHARGE`) and stun themselves on walls.
- In a group the closest comes straight on, the others go left, right and behind (`_place_for`). Never more than two attack one person at once.
- `tools/brawl.tscn` measures it: clicking only loses 30 to 70 health against one or two and dies against three; somebody who plays well with a pipe beats one without a scratch.
- Rick: a roll just before a blow lands is free, hides him and doubles his next hit; always has a revolver; Six Shot.

## How it is built
- A maze is a grid from a seed. Host and guests build the same one, so only changes travel over the net.
- The host runs the dead, the puzzles, the pickups and the shifts. Guests ask, the host answers.
- The dead find their way over the grid (one flow field per player), so moving walls need no navigation mesh.
- One low-poly look: faceted shapes with plain colours, made in code, one shader. Repeated things are drawn as instances.
- Tests play it: mazes from many seeds, every puzzle solved through the same calls the players use, a bot that walks a whole campaign, two and three copies over the net and through a pretend relay.

## The Rows, the first finished zone (the model for the others)
Laid out by hand on a 17 x 17 grid; mirrored and nudged by the seed, the corridors between are new every time (`plan.gd`, `_rooms_rows`).

| Place | What it is for |
|---|---|
| Gate, cornfield | first look, first sleeper behind a fence, scarecrow puzzle, then the harvester starts by itself and breaks a way through the north wall for good |
| Farmhouse | safe: the dead only knock. Something in it is different every time one comes back (five steps) |
| Barn, mill | feed scale and bells. The hogs fall silent before something comes |
| Chapel, camp | lanterns, the hands' graves, the storm cellar to The Freight (opens once The Rows is beaten) |
| Silo | two cranks within nine seconds: two people, or one who runs |
| The room that's there at night | a wall that is only a wall by day |

- **The hour slips** (`director.gd`, `rows.gd`, `mood.gd`): the first time after about three minutes, then every four to six. Five seconds of silence, 48 seconds of night: sleepers rise, one wall opens. Once the hour is taken it stays night.
- **The director** counts blows and pursuers as stress. High stress: nobody new, no events, bandages in chests. Low stress: herds, screams, power cuts, the one in the straw hat.
- **False chalk**: a small "s.", and the line through the four leans the other way. Reading it calls the dead, rubbing it out (crouched) pays.
- **Finds** (`rows_lore.gd`): three sets, 13 pages, kept for good. The Pickards: straw hat. Before us: feed cap. The polite one: nerve. Old tries turn up over several visits.
- All of it lives in `World.st` (night, slips, mow, found, lies, home, pages, fall), so late joiners and a visit that is resumed see the same.
- Places are built in metres from a room's north-west corner. What every hand-made zone shares is in `site.gd` (building) and `local.gd` (story: hour, pages, safe house, the one who watches, last death). A new zone needs a layout in `plan.gd`, a `Site` and a `Local` of its own, and its texts in `story`.

## The Freight, the second finished zone
The same way: `_rooms_freight` in `plan.gd`, built in `depot.gd`, told in `freight.gd`, written in `freight_lore.gd`.

| Place | What it is for |
|---|---|
| Gate | the lesson: a steel plate in the middle, and one of the dead in a cage who hears it |
| Switchyard | breaker puzzle under the crane. When the last one goes green the power fails: five seconds of nothing, then six lamps come back one at a time, far to near, with somebody in a hard hat under each but the last. Then the crane lifts a piece of the north wall out and keeps it |
| Dispatch | safe: the dead only knock. The departures board takes an interest in who reads it (five steps) |
| Cold store | keypad between hanging bags. They all turn round when it opens. Sleepers on the floor |
| Tanks | valves, and three vents: nobody sees into steam or through it |
| End of the line | lantern, the culvert to Main Street (opens once The Freight is beaten) |
| Bay 9 | opens for two on the scale: two people, or one and a dead one |
| The siding | only there when the power's out. Try 44 |

- **Steel** (`plates`): walking rings about twice as far as on dirt, crouching doesn't. There's always a way round, except through the containers that stand across a corridor. Big Carl's galoshes (Bay 9) make it quiet for good, for everybody.
- **Sealed boxes** (three to six, in dead ends): crouched in front of one, one listens. Silence can be loot or the one that keeps still (look at the ground in front), nails and polite knocking are the dead, paper is a page.
- **The train** (`director.gd` calls it): 14 seconds in which nobody hears anything but a shot.
- **The power fails** the way the hour slips in The Rows, and comes back lamp by lamp. Once the hour is taken it's out for good and lamps light up for whoever walks by.
- **Finds**: the night shift (hard hat), more of us (railroad cap), the riders (nerve). 13 pages.
- In `World.st` besides: surge, boxes, rider. The crane and the vents run by the shared clock.

## Main Street, the third finished zone
The same way: `_rooms_main` in `plan.gd`, built in `street.gd`, told in `mainstreet.gd`, written in `main_lore.gd`.

| Place | What it is for |
|---|---|
| Gate | the lesson: a shop window with mannequins on plates, and one without a plate that moves while nobody looks |
| The square | clock puzzle under the clock tower. When it's solved the bell strikes six, shutters jump and show feet, and after the sixth every shop in the zone opens at once. Four have somebody in them; one on the north side goes right through |
| Bunny's bar | safe: the dead only knock. A jukebox that plays the owner's songs only when asked. The bar changes with every visit (five steps) |
| Town hall | portrait puzzle, the judge, an audience of mannequins |
| Truck lot | taco puzzle, and the cook who sells them |
| Church | lantern, graves, the manhole to The Drains (opens once Main Street is beaten) |
| Members' store | opens for a photo with two people in it: a friend, one of the dead, or the mannequin dragged over in three pulls |
| Lost & Found | only there when it's dark (5:59 AM) |

- **Mannequins**: a real one stands on a round plate. Pretenders here wear the same look and have none. Now and then the real ones turn round to whoever isn't looking (everybody sees their own).
- **Cashiers** (three Don't-Knows): bottle 8, bandage 14, taco 12 scrap (+40 health at once). Hit one and his stand is shut for that run.
- **Finds**: the mayor's town (top hat), even more old tries (taco hat), receipts. TDOG's flour (bandages heal 15 more, for everybody). 13 pages.
- In `World.st` besides: open, bought, shut, dummy, juke.
