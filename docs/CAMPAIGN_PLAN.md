# No Pulse: campaign shooter, plan

Status: **approved (story, cuts; Gob stays at the base and isn't playable). Step 1, the core and the map Detour, is built in 6.0.0; 6.1.0 answers the first play-test. Step 2, the rest of campaign 1, perks, parts, upgrades and challenges, is built in 6.2.0. Everything after it isn't.** The maze game is safe on `maze-rebuild` (5.6.0); the older open-town shooter is on `main` (4.8.0).

## 1. Keep, rework, remove

**Keep as it is**
- Connecting: join codes, playit.gg relay, home network, 8 players, late joining, "the host decides, everybody is told"
- The low-poly art kit: people, zombies, props, plants, the walk animation
- Camera collision, text boxes, portraits, menus, settings, key rebinding, safe saves (write, back up, swap)
- The test tools: bots that play, several copies over a bad line or a relay, exe check

**Rework**
| Now | Becomes |
|---|---|
| Main Street, Freight, Drains, Wall models | Building blocks for the four campaigns. New layouts, not the old rooms |
| Zombies on a 1 m grid, about 20 | Walking mesh with links for climbing, vaulting and dropping. Zombie objects reused |
| The small director | The full Director (section 4) |
| One revolver | Six gun types. The old shooter's reload moves, shot sounds and gun numbers come back where they fit; the guns get new low-poly models |
| The Yard | The base |
| Skill points | Levels and small perks per character |
| Camera | Left/right shoulder swap, aim tuned for guns |
| Scrappy's chalk | Survivor messages on the walls of every map |
| Sheriff Dukes, Pretenders, warm ones, Don't-Knows | Boss, special zombie, fast zombies, harmless wanderers |
| Bar with jukebox, taco truck, BBQ | Parts of the base |

**Remove (maze only)**: moving walls, maze layouts, the 15 clue puzzles and their notes, vaults and clocks, the four maze endings.

**Other things that would go. This needs an OK:**
1. This Old Man as a playable character: he is the sick friend now. Board It Up becomes the barricade gadget.
2. Stealth as a main way to play: the sight and noise meters, hiding in corn. Quiet kills from behind stay, and crouching still keeps wandering zombies from noticing.
3. Stamina: free sprinting. Shoving gets its own short limit.
4. Maze dares, medals and lore sets. Challenges and new story notes replace them. The hats stay as unlocks.

## 2. Story
- This Old Man got bitten holding a door for the others. He is turning very slowly, and nobody knows why it is slow. That is why a cure might work.
- He is at the base in every stage: joking, then forgetting names, then talking to his wife as if she were in the room, then mostly asleep.
- Each campaign gives one real step: **what he has -> how it works -> what is missing -> the cure.**
- Ending: the cure works. He wakes up and complains about how somebody hung a door.
- The sack stays shut. Scrappy stays what he is now: chalk on the walls, whereabouts unknown.

| Rescued | Who | What the base gets |
|---|---|---|
| Campaign 1 | Doc Hollis, a cow vet and the last medic in town | Clinic: better medical items |
| Campaign 2 | Wendell, hospital janitor with 90 keys | Supply closet: one more gadget choice, secret rooms hinted |
| Campaign 3 | Marge Tully, train dispatcher | Radio desk: run modifiers for bonus scrap |
| Campaign 4 | Dr. Ansel Crane, who helped cause this | Lab: the last perk tier. Nobody at the base likes him |

## 3. Campaigns
| | Look and weather | Obstacle | Maps | Finale |
|---|---|---|---|---|
| **1. Closed for Business** (town) | Rainy night, neon, quarantine tape | Alarms: cars, shops, checkpoints | Detour - Main Street - Aisle Nine - The Clinic | **Holdout** on the clinic roof until the truck comes |
| **2. Visiting Hours** (hospital) | Night storm, emergency lights | Rising water: low routes close | Parking Deck - Ward B - The Basement - High Water | **Running escape**: the water comes up with Sheriff Dukes in it |
| **3. Dead Freight** (rail yard, factories) | Dusty orange heat, later sparks and smoke | Trains that cut the way | Switchyard - Cold Storage - The Foundry - Last Train | **Defend and repair** the locomotive |
| **4. The Great Wall** (lab) | Ash like snow, searchlights, red dawn | Searchlights and closing bulkheads | No Man's Land - Inside the Wall - The Lab - Over the Top | **Boss fight** on top of the wall, then out with the cure |

Every map: one clear direction, side rooms, flanking ways, at least two places to hold per big fight, one-way drops, a secret room, wall messages, and a few things that change every run.

**First map, Detour:** highway jam on an overpass -> down through a bus -> motel court (wide, several ways) -> laundromat and back rooms (tight) -> flooded underpass or the roofs over it -> checkpoint gate that needs power, with an alarm (the big fight) -> drop into the safe room under a diner.

## 4. Director
- Stress 0 to 1 per player, the highest one counts. BUILD UP -> PEAK (3 to 5 s) -> FADE -> RELAX (30 to 45 s) -> BUILD UP, exactly as in the brief.
- Progress is measured along the route. Zombies live only around the team, appear out of sight at hand-placed doors, windows, vents and fences, and are recycled when left behind.
- Start values on Normal: horde every 90 to 180 s, 10 to 30 zombies, about 30 alive. Scaled for 1 to 8 players.
- Bosses are drawn separately: big boss, quiet threat or nothing, never the same twice in a row.
- All numbers in **one text file, `director.cfg`**, one section per difficulty. F3 shows stress, phase, timers and counts.
- Tested with bots: a weak team, a strong team, one that stands around and one with a runaway. The test fails if the breaks don't happen.

## 5. Zombies
Common zombies sprint at 5 to 6 m/s, a little slower than a sprinting player (6.3).

| Special | Role | Looks | Warning | Counter |
|---|---|---|---|---|
| **Repo Man** | grabs, drags one away | bent under a tow winch, one arm a cable and hook | amber light, winch whine | shoot the cable, or shove him |
| **Fry Cook** | blocks an area | apron, carries a bubbling vat | lifts the vat over his head | shoot the vat: it burns him and those around him |
| **Aisle Nine** | breaks up the team | tall, pushes a full shopping cart | squeaky wheel, lowers head | step aside. The cart tips at a wall and he is stuck under it |
| **Deacon** | calls and speeds up the horde | church bell on his back | three slow rings | kill him, or shoot the bell before the third ring |
| **Steel Plate Steve** | armored | road plates welded on | bangs the plates together | the gas tank on his back |
| **Pretender** | hunts whoever is alone | stands like one of us, too still | moves only when nobody looks | stay together, shove, then shoot |

| Boss | How it takes a team |
|---|---|
| **Big Carl** (crane driver, hook and engine block) | His back opens only while he chases somebody. One runs, the others shoot |
| **Night Watchman** (the quiet one) | Walks his rounds with a flashlight. Stay out of the beam. If he sees you, he drops people in one hit and one has to lure him away from another |
| **Sheriff Dukes** (story, campaign 2) | Can't be killed. Slow him together, and keep moving |

## 6. Characters
| | Active | Passive | Team bonus |
|---|---|---|---|
| Rick | Six Shot: six free shots, each one stuns | A dodge at the last moment makes zombies lose him | Headshots reload a little of everybody's gun |
| Affy | Noisemaker: pulls zombies to it | Sees scrap glint from further off | Repairs and machines go 20% faster |
| Big Moist | Game's Over: takes half the damage, zombies come for him | Hard to knock over | Everybody carries 15% more ammo |
| BD | One of Them: zombies ignore him | Specials notice him late | Whoever he revives is ignored for 3 s |
| Big Bunny Bar | Last Call: stuns everything close by | Shoves go further | Everybody gets one more shove before tiring |
| TDOG | Order Up: three plates of food | Healing others heals him a bit | Medical items heal 10% more |
| Lapper | Ping: shows zombies and items through walls | His gadgets last longer | Specials get marked sooner for all |

Gob runs the campaign board at the base. She stays there and can't be played. Two players may pick the same character, as now.

## 7. Guns and loadout
Two guns per type at first: pistols (revolver, 9 mm), SMGs, shotguns (pump, auto), rifles (burst, full auto), marksman (lever, bolt), heavy (machine gun, grenade tube). Melee can take the place of the secondary.
Four slots: primary, secondary, medical, gadget. Three presets per character.

## 8. Progression
- Scrap found by one counts in full for all. Spent on attachments, equipment and the base.
- Ten levels per character, a choice of two small perks at each: how you play, not raw damage.
- Failed runs still pay XP and scrap. Challenges, hats and outfits, story notes, end screen with awards.
- New save files (`campaign_*.save`). Old maze saves are never opened for writing.

## 9. Order of work
1. **Core** (shooting, movement, zombies, Director, loadouts, co-op) and **Detour finished** -> exe -> stop, play-test.
2. Rest of campaign 1, the base, progression -> exe -> stop.
3. Campaign 2, then 3, then 4, each -> exe -> stop.
4. Horde survival, all modifiers, last polish.

AI teammates are tried in step 1. If they get stuck or ruin fights they stay out, and solo play gets its own Director settings.

## 10. Where the brief changes earlier rules
| Earlier | New |
|---|---|
| Slow zombies, not many | Sprinting hordes, because the brief says so. One number in `director.cfg` slows them down |
| No constant music | Still none: silence in RELAX, music only as it builds and peaks |
| Health only on the screen | Health, ammo, your items and your teammates. Nothing else unless it matters |
| Still true | No lens flare or glow, no weapon-switch sound, no phone ringing, no crow noise, plain short texts, no voices, no frame cap |

## 11. Risks
- 60 FPS in a full horde can't be measured where this is built (no graphics card). It needs a play-test on a real PC.
- Sounds are generated and can't be judged by ear here.
- Controllers are new to this game and can only be tested with pretend input.

## Play-test notes (the rules from here on)
- 6.0.0: maps have to be **dark**: night, lit places stand out, the rest is for the flashlight. That goes for every campaign; its own colours come from its lamps, sky and weather.
- Computer teammates never hurt anybody with a pulse, and getting somebody loose comes before everything else they do.
- Shots need a crack one can hear on small speakers, a jolt one can see, and something that happens to whoever gets hit.
- What a character can do is one key away during a map (Tab). Perks and upgrades go on that same page once they are built.
