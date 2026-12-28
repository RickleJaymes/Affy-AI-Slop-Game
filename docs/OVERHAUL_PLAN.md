# Overhaul plan

The working list for the big overhaul after playtesting. **A new session starts here**: read "How we work", find the first milestone
without a tick, read its findings, go on.

- Source of truth for tone and rules: [`game-design-brief.md`](game-design-brief.md). Look to aim for: [`reference.png`](reference.png).
- Engine: **Godot 4.8.stable**, Forward+, Jolt, GDScript only. State of the game at the start: version 4.1.1.
- How the project is built: [`../ARCHITECTURE.md`](../ARCHITECTURE.md). History: [`../PROGRESS.md`](../PROGRESS.md).

## Status

- [x] **0** Audit and plan
- [x] **1** Remove cars and fix broken items
- [x] **2** Make zombies a real threat
- [x] **3** Skill-based stealth
- [x] **4** Slow the pace and bring the map to life
- [x] **5** Rework Rick
- [x] **6** Camera settings
- [x] **7** Graphics 1: lighting and atmosphere
- [x] **8** Graphics 2: materials, textures and detail
- [x] **9** Graphics 3: image quality and performance
- [x] **10** Quality of life and health pass

## How we work

1. One milestone at a time. At its end: the project opens and runs without new errors, one commit "Milestone N: …" pushed to `main` (no pull
   request), tick here, a short summary (what changed, which files, what is unsure, what to playtest), then **stop until the owner says "continue"**.
   Every milestone, and every change the owner asks for in between, ends with a **portable Windows .exe, without asking**: raise the version in
   `project.godot` and `export_presets.cfg`, run `bash tools/export_windows.sh`, send `build/AFFY-AI-SLOP-<version>.zip` in the chat.
2. Change things, don't just recommend them. No story, characters or mechanics that aren't in the brief, unless asked.
3. Keep signals, autoloads, input actions and co-op working. New actions go into `autoload/controls.gd` (the game registers its input map there, not
   in `project.godot`). Whatever zombies or the world decide, the host decides; friends get it through `autoload/net/`.
4. The town is **generated**: never edit `scenes/world/town.scn` by hand. Change `tools/town/*.gd`, run `bash tools/build_town.sh`
   (it bakes the walking map as well). Characters, perks and story: `tools/story/*.py`.

| What | Command |
|---|---|
| Everything (about 9 minutes) | `bash tools/check.sh` |
| Scripts and resources only | `godot --headless --path . res://tools/script_check.tscn` |
| One test | `godot --headless --fixed-fps 60 --path . -- --stealth-test` (names in `scenes/main/game.gd`, `TOOLS`) |
| Co-op | `bash tools/net_test.sh <part>` |
| Compare pictures | `godot --path . --resolution 1600x900 -- --fixed-views=<dir>`, same six spots every time; High, or `FIXED_VIEWS_QUALITY=0..3` |
| What is wrong on the map | `godot --headless --path . --script tools/map_audit.gd -- docs/map_audit.txt` |
| Windows zip | `bash tools/export_windows.sh` |

**No graphics card here.** The build container draws in software (about 1.5 seconds a picture), so it can count draw calls, triangles and memory, and
compare settings with one another, but it can't measure frames per second as a player gets them. Milestone 9 therefore brings a benchmark the
owner starts on a real computer.

---

## Where the brief, the milestones and earlier wishes disagree

The newest wish wins unless the owner says otherwise. Marked **?** = worth an answer; until then the default is used.

| Point | Brief says | Now | Default |
|---|---|---|---|
| **?** Bite | One bite kills | A lost struggle costs 55 health and infects (death in about 12 minutes) | Done in Milestone 2: a lost struggle kills (in co-op: down, a friend can help up). Blows hurt, stagger and can infect |
| **?** Text cutscene | No cutscenes, players always in control | The text pages asked for in 4.1 freeze the player when alone | Keep the pages until told otherwise |
| Screen | Health, thirst, hunger, noise, nothing else | Also an objective box, asked for in 4.1 | Keep the objective box, add visibility (Milestone 3), nothing more |
| Wall | Three storeys | 96 m, asked for in 4.0 | Stays |
| Rick | Fast, good with pistols; Affy is the scavenger | Same | Milestone 5 wins: Rick scavenges and sneaks. Affy keeps "takes things apart and repairs" |
| Name | No Pulse | AFFY AI SLOP (window, .exe, menu, repository) | Stays; renaming also moves the folder with the saves |
| Cast | Zamlz, Juicy and Gob can be picked | Only in the pages | Not in any milestone, so not done |
| Climbing | They never climb | Right since Milestone 2 | Stays |
| Doors | They don't open doors | Right; a crowd breaks down what players built | Stays (step 6 of the brief has them hammering the store front) |

---

## Milestone 1: Remove cars and fix broken items

**Found**
- 13 cars can be driven (`car_spot` markers, placed by `MotorPool`), beside 111 wrecks that can't. The driving is no `VehicleBody3D` but a class of its
  own: `scenes/vehicles/` (`vehicle.gd` 919 lines, `vehicle_look.gd`, `motor_pool.gd`), `resources/vehicles/`, `ui/dash.gd`, `tools/car_test.gd`.
- 73 lines elsewhere ask about vehicles: player, camera, struggle, wounds, zombie sight and navigation, map and minimap, HUD, banter, saving, and
  the network (`net_town`, `net_crew`, `net_loot`). The pumps only fill cars and cans. Cans still make sense for the generator and as an item.
- The roof turret, trunks of drivable cars, horn and light keys go with them. Saves from 4.x carry car data that has to be ignored, not to crash.
- `tools/map_audit.gd` (full list: [`map_audit.txt`](map_audit.txt)):

| Kind | How many | What it is |
|---|---|---|
| Walk-through scenery | 449 spots | Seen but without collision, taller than a step. 119 reach head height. Most on Main Street (106) and the farms (140): thin posts and rails among them, each needs a look |
| Ground cut off | 111 patches | Zombies can't get there. Most are strips behind the big wall's foot; the real ones: train coaches, fair, plane, fort, yards |
| Trunks inside cars | 62 | Meant to be; the box only has to be reachable |
| Stuck in one another | 6 | Weapon crate (sports store), locker, fridge and crate (taco shop), two crates |
| Trash bags | 24 of 27 | Waist-high heaps one walks through |
| Held only from the side | 31 | Weapons on racks, right; check that the rack is there |
| Floating or doubled props | 0 | But shelves built from boxes do hang: the paint shelf in the hardware store has boards and no frame (picture 4) |

- The street sign on the first corner covers the bar's sign, the word "UP" hangs in the air at the end of Main Street, and leftovers of the old
  story (helicopter pad, nests, old jobs) still have markers.

**To do**
- [x] Turn the 13 cars into wrecks at the same places; remove driving, dashboard, horn, fuel, network and tests that belong to it; load old saves
- [x] Story steps, tips, pages, perks and skills that speak of driving
- [x] Every walk-through spot: collision, or a reason not to
- [x] Boxes in one another, hanging shelves and signs, trash bags
- [x] Look for places to get stuck: a walker that tries every corner, extends `--town-test=walk`
- [x] Bake the walking map again, audit again, compare the numbers

**Done**

| Kind | Before | After | What is left |
|---|---|---|---|
| Walk-through scenery | 449 | 8 | Guy wires of the radio mast and the long tents, boards of the tower that isn't built yet |
| Stuck in one another | 6 | 0 | Only the trunks inside wrecks (75), on purpose: "stuck" in the list means those |
| Trash bags without collision | 24 | 0 | |
| Ground zombies can't get to | 111 | 19 | Slivers along the wall, a raft, a corner of the fort, a shop display, one plane wing (24 m2) |
| Places nobody gets out of | not looked for | 1 | A seat in the plane's tail that can't be got at either |

- **Collision comes by itself now**: `Kit.harden()` goes over everything drawn with `box()` and `pipe()` at the end of a build and makes solid what stands in
  the way (`"soft": true` in the options says no). `-- --solid` after `tools/build_town.gd` lists it by source line. `polygon()` still needs `collide()`.
- **Closed windows** could be jumped through. Boarded ones are solid; whole panes are on the new layer "Pane" (`Layers.PANE`): bodies stop, eyes and bullets don't.
- The baker found "ground" inside solid boxes, `_drop_hollows()` in `tools/build_town.gd` takes it out.
- `tools/map_audit.gd` also looks for traps: a figure of a player's size next to every solid thing, 17,161 places, walks, jumps and drops until it is out.
- The gas station stays, for the cans of the generator: `scenes/world/gas_pumps.gd`.
- Still there for later: markers of the old story (helicopter pad, nests, old jobs). Nobody sees them.

## Milestone 2: Make zombies a real threat

**Why one can run and hack through them now**
- A sprint is 5.7 m/s, a walker 1.7, the quickest 2.5. A full bar lasts 7.7 seconds, 44 metres.
- **Melee locks them.** A walker staggers at 80 damage for 0.8 seconds. Bat (82), machete (88), spear (84), axe and sledge do that with every hit, and
  a bat swings every 0.68 seconds: it never gets a turn.
- Swinging costs nothing but stamina: full walking speed during a swing, no recovery, cancelled by nothing. A bat hits up to 4, a sledge 6 at once.
- Only one of them may strike at a player per 1.1 seconds, so a crowd is hardly worse than two.
- They stand at least 11 metres apart by design (`Residents.APART`), 6 to 10 to a part of town. There are no groups.
- The lunge covers about 2 metres at 4.4 m/s: slower than a sprint. Blows (12 damage) don't slow anybody down.
- On cars: three at the foot of one climb it; fewer just moan every 5 seconds. Nothing happens to somebody up there for a long time.
- Walking: one path per zombie through `NavigationServer3D` over 100 `NavigationRegion3D` tiles; no agents, so they don't give way to one another.
- Good already: near, middle and far ones think at different rates, a pool of 120, a budget for paths, groans of their own.

**To do**
- [x] Melee: committed swings (slower walking, no turning around), recovery after a miss, more stamina, fewer hit at once, staggering that wears off so
      nobody can be locked; swinging next to a second one risks a grab
- [x] Goal, checked by a test that fights with good timing: one alone is beatable, two are a real risk, three win
- [x] Lunge faster than a sprint over the last steps, a grab to break free from or be stabbed out of, blows that stagger the player
- [x] Losing the struggle, see the table above
- [x] Cars and other low things: hands at the legs pull one down, a crowd rocks the car and throws one off, standing there makes noise
- [x] No climbing any more (`zombie_climb.gd`); only roofs with a ladder are safe, and few of them
- [x] Groups in the places with loot, more in all, noise draws those nearby
- [x] `NavigationAgent3D` with avoidance for the near ones; far ones stay on the cheap path
- [x] Groans that grow as they come closer, the screen answers when one is close (no jump scares)
- [x] Time per frame with the new numbers (`--zombie-bench`), co-op tests

**Done**

`--fight-test` lets a practice fighter with good timing (steps aside when the arms go up, hits what has missed) fight 32 times. Final numbers:

| Against | Won | Fights | Notes |
|---|---|---|---|
| One, bat | 100 % | 64 | about 80 of 100 health left, a grab in every second or third fight |
| Two, bat | 48 % | 128 | about 30 health left. Machete 47 %, shiv 3 % (32 fights each) |
| Three, bat | 0 % | 96 | dead after about 10 seconds |

Sixteen fights are too few to tune by: the same rules gave 31 % once and 12 % over 64.

| | Before | Now |
|---|---|---|
| Lunge | 2 m at 4.4 m/s | from 1.8 m beyond its reach at 6.9 m/s, a sprint is 5.7 |
| A blow | 12 damage | 16 (stiff ones 28), throws one back and off balance |
| Swing | full walking speed, no price | 42 % speed, hardly turns, a third of a second open afterwards, 1.8 times as long after a miss, 19 to 42 stamina for most weapons |
| Hit at once | 4 (bat), 6 (sledge) | 2 and 3, and each further body takes about half |
| Stagger | every hit | each one makes the next harder to get and shorter |
| Losing the struggle | 55 health | dead (co-op: down) |
| In each part of town | 6 to 10, at least 11 m apart | 10 to 20, groups of 3 to 5 near loot |
| Time per frame, 24 / 40 / 60 alive | 3.3 / 4.6 / 6.7 ms | 3.6 / 4.4 / 6.0 ms (processor of the build container, not a player's) |

- **Grab** (`struggle.gd`): sure if the player is open, off balance, out of breath or a second one is near, otherwise 60 %. Three seconds. Hammer the key, stab after
  0.8 s with a blade, or a friend's blow. It is loud (13 m). Friends read "GRABBED" over the name.
- **Low things** (`zombie_perch.gd`, `zombie_reach_state.gd`, `car_roof.gd`): hands at the legs up to 2.3 m; three or more rock a car until one falls; a car
  makes noise under whoever stands on it. `zombie_climb.gd` is gone. They still walk up stairs that players built.
- **Roofs** (`ladders.gd`, `Kit.roof_ladder`): two have a ladder, one behind Main Street (31, -20), one behind the clinic in the south (40, 156). Nothing else that high can be
  reached by jumping, except the bridge, which can be walked on, and two small spots at the wreck of the plane and in the east (98, -74).
- **Walking**: `NavigationAgent3D` for the ones up close, giving way to each other within 26 m; the others stay on the cheap path.
- **Tension**: groans within 18 m, louder and more often the closer; the edge of the screen darkens from 8 m, only for one that is after the player.
- Those who wait below a roof may stand inside the house: then the ladder outside is a way out.

## Milestone 3: Skill-based stealth

**Found**
- Sight is good groundwork: rays to head, chest and hips, a field of view, posture, speed, distance, an impression that grows and fades.
- Light has two values, sun or shade (32% less). Dark rooms, lamps, shop lights and neon make no difference; only one's own flashlight does.
- **The ground makes no difference to noise.** Footsteps sound different on five surfaces, but walking is always 5.5 metres and running 16.
  Crouching is always silent, whatever is underfoot. No broken glass.
- Noise goes through walls as if they weren't there.
- The screen shows noise, and thin arcs for who is looking. Nothing says how visible one is.
- The quiet kill: a single press anywhere outside its front (cosine 0.2), then it plays by itself. Nothing to get wrong.

**To do**
- [x] A light value from sun, shade, rooms and lamps; the same for every player, decided where the player is
- [x] Noise by surface, speed and posture; walls dampen it; glass and metal are loud even crouched
- [x] Two small gauges: how visible, how loud
- [x] Quiet kill: only an unaware one, from close behind, a moment to hit; too early or too late and it turns around
- [x] Friends count for themselves; tests for every factor

**Done**
- `scenes/player/exposure.gd`: light where one stands (sun 1, open shade 0.45, deep in a room 0.1, lamps with a clear line take the dark away), posture,
  speed, pressed against cover. `ZombieManager.conspicuous()` puts it together; the dead and the gauge use the same number. In the dark they see 42% as far.
- Any light that should give somebody away belongs in the group `lamp` (`Exposure.LAMPS`).
- `Player.UNDERFOOT`: what a step on grass, dirt, concrete, wood, metal and glass is worth, standing and crouched. Landing from a jump counts, too.
- Broken glass under broken windows (`Kit.shards`, group `shards`, `Town.on_shards`), with its own step sounds. There is no gravel in town.
- A wall between a noise and a zombie leaves 55% of a small one and 90% of a very big one.
- `takedown.gd`: `beats` are the moments for the second press. 0.3 s wide with everything right, about half of that from the side, standing, with one uneasy.
- One that has no idea goes for the friend who stands out most, not for the nearest.
- Milestone 4 can lay loud ground anywhere with `Kit.shards`.

## Milestone 4: Slow the pace and bring the map to life

**Found**
- Main Street and the cross street are straight, 8 metres wide and 400 metres long, with a few barriers and some wrecks: one looks and runs from one end to the
  other. Elm Street the same over 160 metres. The farms are open fields.
- Yards are divided, but hardly any alley is a real alternative. No street is blocked, no building collapsed.
- 12 hiding places for the whole town, 58 covered bodies, 87 rocks, one table for a birthday: scenes are there, but thin outside of the middle.
- Sound in the world: jukeboxes, wind chimes, flies, dogs, rats, car alarms, now and then something creaks. Most rooms are silent.

**To do**
- [x] Blocked streets, debris, fences with holes, alleys and collapsed houses, so that no free line is longer than about 40 metres; always two ways
- [x] Loud ground on the short ways (needs Milestone 3), quiet ones that take longer
- [x] What happened here: every building tells one thing, without new story
- [x] Sound from places (`AudioStreamPlayer3D`): creaking, dripping, loose sheet metal, humming lights
- [x] Bake again; the campaign must still be possible to finish (`--story-test`), no shelter cut off, bricked doors still find another way
- [x] The map doesn't grow

**Done**
- `tools/run_audit.gd` measures how far one can run straight on, from every fourth metre in 24 directions. The share of open ground that lies on a run
  of more than 40 metres, and the longest run (it was up to 280 m before):

| Part | Before | Now | Longest before | Longest now |
|---|---|---|---|---|
| Main Street | 67% | 6% | 189 m | 69 m |
| The Airfield | 97% | 6% | 258 m | 53 m |
| South Side | 94% | 7% | 236 m | 82 m |
| The Farms | 96% | 4% | 225 m | 65 m |
| Motel and Swamp | 97% | 10% | 189 m | 58 m |
| Elm Street | 63% | 9% | 130 m | 56 m |
| Fort Maybe | 68% | 23% | 149 m | 55 m |
| The North Ridge | 91% | 4% | 280 m | 58 m |
| The Railway | 94% | 6% | 280 m | 60 m |

- `tools/town/barricades.gd` builds it, with its own dice, after everything else: an uneven net of stone walls, hedges, board and sheet metal fences,
  dead trees, bales, sleepers, barriers, furniture and rubble over every part of the town. Each side of a mesh has a gap, each middle something in it.
  Then it looks for the runs that are left and puts something across each.
- By hand: Main Street is closed twice (by the gun store and by the police station, where fronts came down), so one goes round the back, by a loud way or a
  slow one. Wrecks, fallen poles and trees, containers and barriers on the crossing, on Elm Street and behind every gate.
- Eleven houses have come down. One corner of each still stands, with something to find, and often somebody in it.
- About two gaps in five are loud: broken glass, sheet metal, dry boards. 68 fences have a hole that only somebody crouching fits through; the dead don't.
- `tools/town/tales.gd`: one scene in every building, without words and without new story. Twelve kinds: packed and never left, dragged out, a
  sickbed, a table still laid, a body with candles, rain through the roof, a last stand, shut in, waited, ransacked, burnt, slept in.
- `scenes/world/place_sounds.gd`: about 130 places that creak, drip, rattle, hum, buzz, clink or flap (`AudioStreamPlayer3D`, the eight nearest at most). The
  sounds are generated (`tools/art/sounds.py places`).
- Navigation baked again. `--town-test=ways` closes 70 routes in three places each and always finds another, and crouches through the holes.
- The map has the same size, the same wall, the same gates. `tools/check.sh`: all passed, 1,473 checks.
- What it costs (High, the six places above): 0 to 23% more draw calls (Main Street 490 to 540), 6 to 15% more triangles. 24 zombies: 2.96 ms per frame
  on the processor (3.44 after Milestone 3).

## Milestone 5: Rework Rick

**Found**
- Now a gunman: Too Smooth, Pinky Rings; Money Shot, Smooth Exit, Get Out the Jam, Not on the Suit; 14 perks, a third of them for guns.
- BD sees and is heard 30% less already, and Lapper searches 35% faster. Rick has to be better at loot than both without taking over BD's kills.
- Missing numbers (`PlayerRole.STATS`): crouch speed, quality of loot, silent opening, seeing loot. Containers take 0.8 to 0.9 seconds to open and make no noise
  for zombies at all, so "silent" means nothing yet.

**To do**
- [x] The missing numbers, and noise for opening things
- [x] New passives, four skills and 14 perks: crates with more and better in them, faster searching, 60% faster crouched, quieter, seeing crates from further away
- [x] In co-op the opener's luck counts, once per crate; the host decides
- [x] Compare all eight in one table; portrait, page and tests

**Done**
- Numbers anybody can be given now (`PlayerRole.STATS`): `crouch_speed`, `step_noise`, `open_noise`, `loot_luck`, `loot_sight`.
- Going through a container is heard: 3 m (cabinet, medical box) to 9 m (supply drop), `ContainerData.open_noise`. 40% of that once it has been searched.
  Chests people build stay silent.
- Luck: entries of a loot table that weigh less than half the average are rare and turn up more often, and so do guns and their parts.
- Rick is written in `tools/story/people.py`; `resources/characters/rick.tres` comes from there. His old skills are gone with their numbers. The script behind
  Get Out the Jam is deleted; Money Shot's stays, since Lapper's Root Access uses it.

| Rick | What it does |
|---|---|
| Finders Keepers (passive) | Every second container holds something extra, rare things 50% more often, searches 40% faster |
| Smooth Operator (passive) | 60% faster crouched (3.04 m/s, others 1.9), opens everything without a sound |
| Cases the Joint (40 s) | 14 s: everybody sees what hasn't been searched within 35 m, through walls |
| Soft Shoe (20 s) | 12 s: no step makes a sound, on any ground. Running does |
| Second Look (level 4, 30 s) | A searched container gives something once more, once each |
| Smooth Exit (level 8, 40 s) | Slides 10 m, unseen for 8 s |
| Perks | An Eye for It, Leather Soles, Light Fingers, Trunk Space, Doesn't Sweat, Pinky Rings, Knows the Whole Block, By the Handful, Tailored, Only the Best, Third Time's the Charm, Silk Lining, Owns the Floor, Not Like This |

**Against the others** (before perks)

| | Extra find | Rare | Search | Noise | Seen | Crouched | Good at |
|---|---|---|---|---|---|---|---|
| Rick | 50% | +50% | +40% | opens silently | - | +60% | loot, getting around unnoticed |
| BD | - | - | - | -30% | -30% | - | quiet kills, not being noticed |
| Lapper | - | - | +35% | -15%, friends too | - | - | knowing where they are, crafting |
| Affy | - | - | takes apart +40%, a third more | - | - | - | scrap, repairs |
| Big Moist | - | - | - | - | - | - | guns and bows |
| This Old Man | - | - | - | - | - | - | building |
| Big Bunny Bar | - | - | - | - | - | - | health, breaking free |
| TDOG | - | - | - | - | - | - | food, blades |

- Measured over 600 crates: 1.3 to 1.4 things in each for Rick, 0.9 for the others. In pieces 3.6 against 2.5, with his two loot perks 4.4. Medkits and
  doses in medical boxes: 60% more.
- `tools/check.sh`: 1,486 checks. Two failed by timing and are steady now (the fall from a car roof in the stealth test, the count of nights in the co-op test).
- What he pays for it: no more damage, health or strength from anything. His pistols are down to one perk that draws and reloads faster.

## Milestone 6: Camera settings

**Found**
- Over the right shoulder since 4.1.1. `O` swaps, `X` only while aiming. No choice in the settings and the side is forgotten. No `SpringArm3D`: the rig casts
  three balls itself so that it neither jumps nor sticks in walls (`--camera-test`, 23 checks).
- Settings are saved with `ConfigFile` already (`user://settings.cfg`).

**To do**
- [x] Settings > CAMERA: right shoulder, left shoulder, centered; saved
- [x] One key to swap at any time, shown in the controls
- [x] `SpringArm3D` for the distance, without losing what the test checks

**Done**
- `camera_side` in the settings: 1 right, -1 left, 0 centred. Saved in `user://settings.cfg` (`ConfigFile`), also when it is changed with the key.
- `H` swaps the shoulder at any time (`O` still does, and `X` while aiming). From the centred view it goes to the right shoulder.
- Centred, the camera hangs 0.7 m above the head (0.45 m aiming), otherwise the head would be in front of the crosshair. Over the shoulder nothing has moved.
- `CameraRig/Pitch/Arm` is a `SpringArm3D` with the same ball the rig feels with. The camera hangs beside it and not on it: as its child it jumped back and forth
  between two pictures (0.36 m at a corner, 0.15 m now), because the arm only looks 60 times a second.
- `--camera-test`: 42 checks (was 23), with walls on both sides, centred, the keys and the file.
- `tools/check.sh`: two of about 1,500 checks failed, both by how they measured (too few crates in the loot test, a head as wide as the shoulders in the
  centred camera test). Corrected, and those two parts passed four and three times in a row.

## Milestone 7: Graphics 1, lighting and atmosphere

**What makes it yellow, flat and dated** (measured on the pictures in `screenshots/before/`)

| Picture | Average red, green, blue | Pixels that are warm |
|---|---|---|
| Reference | 102, 100, 100 | 29% |
| 1 Main Street | 129, 100, 73 | 95% |
| 2 Gas station, 3 Elm Street, 5 wall, 6 farm | red about twice blue | 99 to 100% |
| 4 Hardware store | 48, 34, 23 | 76% |

- The sun is orange (1.0, 0.73, 0.42) at 2.4, and so are horizon, clouds, fog and ambient (`DayNight.KEYS`, 16:00). Nothing cool is left for contrast.
- **The haze does it twice**: normal fog plus volumetric fog, both brown. From 40 metres on everything has one colour, the farm is a brown sheet.
- The sky: the wall covers most of it, and what is left has one blue tone with hardly a cloud. The reference lives from its heavy sky.
- Shade gets a high ambient (2.75) of one colour: no contact shadows, things don't stand on the ground. SSIL and reflections only on Ultra, no global illumination.
- Exposure 1.55, contrast 1.12, saturation 0.86 and a grading ramp on top hide what the light does wrong.
- Rooms are lit by orange spots and reflection probes with a fixed ambient; corners are flat.
- Colours for a night that never comes are still in there.

**To do**
- [x] A low sun from behind broken grey-blue cloud, neutral light, cool shade; sky with depth, clouds that are lit from the side
- [x] One fog, thin, cool, more with distance; the wall stays visible from Main Street
- [x] Soft shadows, contact shadows, SSAO, SSIL; SDFGI where the card can do it, compared with what the probes give
- [x] Exposure and grading from scratch, no effects on the list of things to avoid
- [x] Rooms: darker than outside, readable; stealth values (Milestone 3) match what one sees
- [x] Same six pictures, same measurements

**Done** (pictures: `screenshots/milestone_7/`, same places, quality High)

| Picture | Before: red, green, blue | Now | Warm before | Now |
|---|---|---|---|---|
| Reference | 102, 100, 100 | | 29% | |
| 1 Main Street | 129, 100, 73 | 112, 106, 100 | 94% | 48% |
| 2 Gas station | 102, 78, 55 | 61, 59, 57 | 97% | 23% |
| 3 Elm Street | 154, 120, 84 | 83, 82, 78 | 99% | 35% |
| 4 Hardware store | 48, 34, 23 | 50, 43, 37 | 94% | 54% |
| 5 The wall (sunny side) | 140, 106, 74 | 120, 110, 98 | 99% | 95% |
| 6 Farm | 163, 125, 83 | 77, 75, 64 | 100% | 40% |

- `DayNight`: one light instead of a table for a day and a night that never come. The sun stands where it stood (stealth counts on that), pale warm
  instead of orange; the shade is cool. Only clouds, rain and lightning change anything.
- `sky.gdshader`: heavy grey-blue cloud with a body, torn open and lit through in front of the sun. No stars, no moon.
- One thin, cool haze. Nothing within 15 metres, 0% at 40, about a quarter on the wall at 200. Volumetric fog is gone.
- Exposure, contrast and saturation from scratch, no grading ramp. Nothing from the list of effects to avoid; glow only on real lamps.
- Shadows: sharp at the foot, softer further out. **Godot has no switch for contact shadows** on a sun; the seam where things meet the ground comes
  from SSAO with a small radius (Medium and up) and SSIL (High and up).
- SDFGI only on Ultra. It switches off the base light of the rooms (hardware store: average 20 instead of 43, 40% of the picture black), so on Ultra each
  room gets a soft lamp without shadow (`DayNight._fill_rooms`).
- Rooms: base light half of that outside, shop lamps less orange. Stealth values from Milestone 3 fit: sun, shade and room are told apart by eye.
- Wall: greyer concrete, and light that the town throws back, so the shaded side keeps its drawing. The rest of it is Milestone 8.
- Found on the way: the player's body was 10% see-through all the time over the shoulder (small specks on the coat). Solid now, with a check.
- The full check found two old faults: loners were put anywhere 40 metres off without asking whether somebody was looking (`WaveSpawner.spawn_ambient`),
  and after starting over the zombies asked for tiles of the last town (`ZombieManager._is_on_the_map`). Both fixed. `tools/check.sh`: all passed, 1,518 checks.
- Cost, software rendering without a graphics card, so only good for comparing. High: Main Street 463 to 444 ms, Elm Street 430 to 455, hardware store
  385 to 457. Medium: 646 to 641, 601 to 679, 565 to 592 (two at a time, so noisier). Real frame rates need a real card (Milestone 9).

## Milestone 8: Graphics 2, materials, textures and detail

**Found**
- Two shaders carry the town (`surface.gdshader`, `wall.gdshader`), so what gets better there gets better everywhere. All textures are 1024 pixels with
  normal and roughness maps.
- The wall is one concrete texture under a grid of noise: from afar it looks like woven cloth. Its buttresses hardly show.
- Rust is one pattern of blots on everything: pumps, doors, shelves, poles, gates.
- Edges are razor-sharp and most things are plain boxes; paint cans, goods and signs look like building blocks.
- Glass is one flat grey, asphalt has large stains but no patches, cracks or edges, sidewalks no weeds in the joints.
- Grass is good up close, but one colour of straw, and stops abruptly at paths.

**To do**
- [x] Shaders: rust from edges and below, dirt from rain, worn edges, puddles only where water would stand
- [x] Wall: panels, buttresses, stains, ivy, edge with rebar and watchtowers as in the reference, same size and collision
- [x] Asphalt, concrete, wood, sheet metal, cloth, glass with dirt; scale checked everywhere
- [x] Weeds, leaves, paper, debris, decals
- [x] The poorest models again: pump, hydrant, dumpster and sofa in Blender; goods, tins and shelves in the town builder; same size, shape, collision. Doors keep their shape and got the new wear
- [x] Where each outside asset is from, with its licence, in `ASSETS_LICENSES.md`

**Done**
- `surface.gdshader`: every box now knows where its edges are (second UV, written by `kit.gd`). Rust starts at edges and low down and stains what is
  under it, paint comes off at corners, rain runs down from the top, roads have squares that were dug up and filled. What each material does is one table,
  `WEATHER` in `tools/build_town.gd`. Nothing of it is reckoned beyond 55 m.
- `prop.gdshader` (cars, props): small bites of rust from below and from the seams with a stain around them, instead of large blots. Mud on the townspeople's clothes.
- Textures redrawn: asphalt, paving, trim, boards, corrugated sheet, metal, brick (less red). New: `cast`, poured concrete for barriers and pillars, which used
  to wear a paving pattern (that was the wrong scale). New `glass.gdshader`: dust in the corners and dried runs, still clear enough to be seen through.
- The wall: calm large panels, long dark runs, damp and ivy from below and above, heads on the buttresses, eight watchtowers, bare iron on the lip, all out of
  reach and without collision. Same size.
- `tools/town/overgrowth.gd` comes last and feels its way with rays: 13,195 weeds and ivy leaves in 134 MultiMesh groups (gone beyond 58 m), 1,454 patches
  of moss, 752 runs of rain under eaves, cracks, potholes, oil, skid marks, leaves in the gutters. Own dice, so the map is the same to the last piece:
  `map_audit` gives the same numbers as before.
- Goods: labelled boxes and tins (`goods.png`, plain words). Pump, hydrant, dumpster, sofa: `tools/art/blender/props.py` to `.glb`, then `tools/bake_glb.gd`.
- Grass is green in places. Leaves on the sidewalks no longer float 7 cm above them.
- No outside assets. The font used to draw the labels is named in `ASSETS_LICENSES.md`.
- New check in `town_test` (`_test_wear`).
- Cost, High, software rendering, before (4.4.0) and after, two or three runs each; the same build differs by up to 20% from run to run. Main Street
  459, 516, 585, 474 before, 588, 589, 500, 523 after; farm 519, 445 before, 508, 511 after; Elm Street 571, 457 before, 509, 516 after; hardware store
  427, 403 before, 505, 445 after. So outside about level, inside, where everything is close, some 10 to 15% more. Weeds, marks and the wall made no
  difference one could measure. Draw calls on Main Street 597, triangles 757,000 (490 and 597,000 at Milestone 0). Milestone 9 looks at it on real numbers.
- Puddles were left as they are: only on level ground and only when it is wet.
- `tools/check.sh`: 1,523 checks fine, but two of the two-player groups (`world`, `plot`) ran out of time in that run, so the run as a whole did not pass.
  Repeated at the same load, both passed 3 times out of 3. With more load on the machine different steps time out each time, in 4.4.0 just the same
  (2 of 3 runs), so it is the test machine and not this milestone. Milestone 10 should make these tests wait more patiently.
  Found while building 4.6.0: the "what a zombie drops" check was not about timing. It killed 60 zombies, of which one in 23 leaves something, so
  7 runs in 100 found nothing. It is 400 now.
- Pictures: `docs/screenshots/milestone_8/`.

## Milestone 9: Graphics 3, image quality and performance

**Found** (High, 1600 x 900)

| Spot | Draw calls | Triangles | Shadow draw calls | Shadow triangles |
|---|---|---|---|---|
| 1 Main Street | 490 | 597,000 | 179 | 497,000 |
| 2 Gas station | 477 | 505,000 | 240 | 344,000 |
| 3 Elm Street | 549 | 639,000 | 184 | 351,000 |
| 4 Hardware store | 195 | 294,000 | 178 | 324,000 |
| 5 Big wall | 93 | 311,000 | 69 | 58,000 |
| 6 Farm | 302 | 394,000 | 234 | 315,000 |

- Light on draw calls, so there is room for detail. 591 MB of textures, 93 MB of meshes.
- FXAA alone on Low and Medium, MSAA 2x on High, 4x on Ultra: fences, wires and grass shimmer. No TAA, no FSR 2.
- The four presets exist and switch everything at once. Anti-aliasing, shadows, SSAO, SSIL, fog, reflections and grass can't be chosen one by one.
- `MultiMesh` for grass and litter, ranges of visibility, occluders and 65 reflection probes are in place.

**To do**
- [x] Anti-aliasing (TAA or FSR 2 against MSAA), filtering, shadow edges
- [x] Every costly effect a setting of its own, the presets fill them in
- [x] Probes and screen-space reflections where something reflects; ranges, LODs, occluders for what Milestones 4 and 8 added
- [x] A benchmark in the game that walks the six spots and writes down frames per second, for the owner's computer; goal 60 at 1920 x 1080
- [x] After pictures in `screenshots/after/`

**Asked for on the way**: no phone rings any more (one can still pick them up), crows fly off without a sound, and there is no music in town except what
somebody puts on at a jukebox. The title screen keeps its song.

**What it costs** (Main Street, 960 x 540, software rendering, one process, one thing changed at a time; a frame of the new High with SMAA is 600 ms)

| Change | ms | Change | ms |
|---|---|---|---|
| **All that Ultra used to switch on** | **1,749** | Shadows Low / Medium / Ultra | 570 / 551 / 641 |
| MSAA 4x | 1,544 | Contact shade (SSAO) off | 499 |
| Global illumination (SDFGI) | 766 | Grass Medium / Ultra | 610 / 631 |
| FSR 2 at full size | 755 | Distant detail Medium | 577 |
| TAA | 623 | Texture filter 2x / 16x | 548 / 631 |
| FXAA / none | 586 / 581 | Bounced light (SSIL), reflections (SSR) | 595 / 613 |

**Done**
- `autoload/graphics.gd`: a preset is now a list of effects, and each effect is a setting of its own (`gfx_aa`, `gfx_shadows`, `gfx_ssao`, `gfx_ssil`,
  `gfx_ssr`, `gfx_gi`, `gfx_glow`, `gfx_grass`, `gfx_detail`, `gfx_filter`; -1 = as the preset says). Choosing a preset sets them all again.
- High no longer has MSAA 2x and SSIL, Ultra no longer MSAA 4x, global illumination and an 8192 shadow map. They can still be switched on one by one.
- Anti-aliasing: TAA from Medium up, at 95% size and sharpened with FSR 1. Compared on moving pictures against one with four times the pixels: flicker 1.9 before the sharpening
  (SMAA 3.3, FSR 2 3.4), wires stay whole. FSR 2 leaves holes in moving people, so it is only a choice.
- Shadow grain: soft shadows are made of noise. Only TAA and FSR 2 smooth it, so without them the edge is a crisp one.
- Texture filter 2x to 16x by preset, sharper mip levels with TAA.
- The clouds move through a global shader value. Before, every step of theirs (ten a second) made the light of the whole sky be worked out again.
- Ranges and LODs looked through: whatever is smaller than 12 m already disappears between 14 and 95 m, grass, weeds and litter are `MultiMesh` or merged,
  65 probes and the occluders stay as they were. SSR is part of Ultra, for wet ground and glass.
- `scenes/main/benchmark.gd`: Settings > Graphics > MEASURE FRAME RATE (title screen). Six places, four qualities, ten effects, with ten of the dead in the
  street; frames per second, the worst hundredth, graphics card and processor in ms, and which quality keeps 60. Written to `user://benchmark.txt`.
- Values that are only tried out are never written to the settings file (`Settings.set_value(..., false)`).
- **Not measured: frames per second on a real graphics card.** There is none here. The goal of 60 at 1920 x 1080 is open until the benchmark has run on the
  owner's computer. The game itself (no drawing, ten of the dead) stays below 7 ms a frame on a 2.3 GHz server processor.
- `tools/check.sh`: all 1,534 checks passed, with a new one for the benchmark (`--menu-test=measure`).
- Pictures: `docs/screenshots/after/`, same six places as `before/`.

## Milestone 10: Quality of life and health pass

**Known already**
- Three interface items are left over at the end of a windowed run; two render instances after each game with friends; with a software renderer the
  program sometimes doesn't end after closing.
- Four edges of the walking map lie too close together, a warning at every start (gone with the next bake, hopefully).
- Hunger, thirst, infection and healing have only been balanced by scripts.

**To do**
- [x] Every warning and error in the output of every test and of a normal game
- [x] Health, damage, hunger, thirst, sickness from water: a table of what kills how fast, then corrected
- [x] Prompts, backpack, menus
- [x] Final summary: all changes, before and after pictures, numbers, what to playtest first

**What kills how fast**

| What | How fast it kills or costs |
|---|---|
| One blow | walker 16, fresh one 16, runner 13, hardcase 26, of 100. Two in five open a wound |
| Losing a grab | dead at once (with friends: down) |
| Bleeding, untreated | 0.7 a second, 143 s from full health |
| Infection | a bite brings 40%, about 12.5 minutes to live. A small one (below 10%, no bite) **now heals itself** if one has eaten and drunk; before, any scratch killed in about 28 minutes |
| Hunger, full to empty | 38 min (a run starts with 23.5 min), running x1.6; after that 200 s |
| Thirst, full to empty | 27 min (a run starts with 15 min), running x1.6; after that 200 s |
| Dirty water, dirty rag | 40% and 30% risk of 4% infection |
| Healing by itself | 0.12 a second, 25 s after the last blow, food and water above half |
| To be found in the whole town | food for 269 min (was 272), **clean water for 102 min (was 43)**, dirty for 181 (185), medicine for 182 health |

**Fixed**
- Bleeding and hunger could be "dodged" and said so on the screen over and over.
- Getting well after a fever gave health for nothing. Health above the lowered maximum stayed there.
- The quick heal key used a dirty rag although a clean bandage was there, and nothing against an infection at full health.
- The poultice could only be made after chapter 4, long after one needs it.
- With friends: whoever was given up until morning came back bleeding and starving, and was down again at once.
- Hunger and thirst went on after death.
- Memory: every friend who joined left pieces behind that were never freed (the "two render instances" known since 4.0), and so did the health page.

**Better to use**
- Prompts: "HOLD" before a key that has to be held, "too heavy" or "no room" before one picks something up, "loud" before one opens something that
  carries far, how to stop while eating or bandaging, and which key eats or drinks when it gets urgent.
- Backpack: the mouse over something is enough to read about it. A number puts it on that key, the throw key drops it (with Shift just one). "Drop one" button, weight of the
  stack, larger help text, and the keys shown are the ones that are really set.
- Health page: "Eat" and "Drink" take what wastes least, clean before dirty.
- Settings: a line at the bottom tells what each row does and what it costs.
- The end says what it was that killed.

**Checks**
- `tools/check.sh`: all 1,551 checks passed. It fails on anything leaked now, too. The co-op tests wait longer on a busy computer. New checks for all of the above in `loot_test`
  and `town_test`.
- The walking map's edge warning went away with the bakes of Milestones 4 and 8.
- Still open: 60 frames a second at 1920 x 1080 has never been measured on a real graphics card. In the container, without one, the program sometimes
  takes long to end after closing.
- Everything at a glance: [`OVERHAUL_SUMMARY.md`](OVERHAUL_SUMMARY.md).

## 4.8.0: after playing 4.7.0

Asked for: health only on the screen, a camera that feels like third person and never loses the body at a wall, new walks, more fun, bugs.

**Camera**
- The cause of the missing head and shoulders was a shader of our own: it dissolved whatever part of the body came within 75 cm of the lens. It is gone, with its two materials.
- Closer: 2.05 m behind (was 3.0), aiming 1.2 m, running 30 cm further, crouched 25 cm closer. Seen from the knees up, left of the middle.
- With a wall right behind, the view moves in to the neck and the head and shoulder stay in the picture. With a wall at the shoulder it looks over the head, as before.
- `--camera-test` turns on the spot next to walls, in corners, alleys, closets and low rooms and fails if the body is missing in a single picture.

**Screen**
- Health. Food, water, eye, noise and breath only with "Everything on the screen"; otherwise they are on the HEALTH page, and a notice tells when it gets urgent.
- What to do next and the marks in the world fade as well, and come back after a look at the map or a menu.

**Walks** (`tools/walk_sheet.tscn` films them without the town and measures sliding feet)
- People: the foot lands on the heel, rolls over the ball and stays where it is; hips and shoulders turn against each other, arms hang while walking and fold while running, bodies lean into turns. Feet go where the body goes: sideways and backwards they used to scissor forwards.
- The dead have four ways to walk: one leg dragged, stiff, falling forwards, shuffling. The carrying foot stays put. 60 of them cost 4.9 ms a frame on the processor (6.0 after Milestone 1).

| Carrying foot slides, mm a tick | Before | Now |
|---|---|---|
| Walk / sprint / sneak | 37 / 79 / 19 | 13 / 18 / 9 |
| Sideways / backwards | 55 / 25 | 11 / 6 |

The two were not measured quite alike: before it was the ankle, now it is the ball of the foot.

**What keeps one going**
- Unseen (`scenes/player/unseen.gd`): a quiet kill, a place searched with nobody after one, and getting away (counts twice) make a streak. Each is worth 10% more experience, up to double; every fifth brings something. Being seen only puts it at risk, a blow ends it.
- Small goals (`scenes/player/small_goals.gd`): three at a time out of eight kinds, a bit harder every third one. Each pays experience and something useful, every third a hand of three lessons.
- The end of a run and the records show the longest streak and the goals done.
- Everybody has their own with friends, and both are saved.

**Hands**
- A swing hangs for 0.07 s where it hits. A click up to 0.3 s too early still swings. Starting and stopping is quicker; the speeds are the same, because the stealth balance hangs on them.

**Checks**: all 1,551 checks of `tools/check.sh` passed, and the 22 of the new `--loop-test`; the camera test is stricter.
