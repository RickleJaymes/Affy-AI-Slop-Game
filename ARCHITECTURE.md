# AFFY AI SLOP — Architecture Plan

Original third-person zombie survival game. Godot 4.8, GDScript, Forward+.

## Guiding rules
- **Data-driven**: weapons, zombies, items, recipes, structures and waves are `Resource` scripts
  with `.tres` instances under `resources/`. Tweak numbers there, not in code.
- **Small focused scripts**: one responsibility per script, composed as child nodes
  (components) instead of god-scripts.
- **Decoupling through signals**: cross-system events go through the `Events` autoload bus;
  parent ↔ child talk uses direct calls (down) and signals (up).
- **Every milestone ends playable**, verified by `tools/check.sh` (parse check + timed headless run).

## Folder structure
```
affy-ai-slop-game/
├─ project.godot
├─ autoload/                 # global singletons (kept tiny)
│  ├─ events.gd              # Events: global signal bus
│  ├─ settings.gd            # Settings: user prefs, persisted to user://settings.cfg
│  ├─ controls.gd            # Controls: default input map + rebinding persistence
│  ├─ game_state.gd          # GameState: day, wave, kills, run stats          (M3+)
│  ├─ audio_manager.gd       # AudioManager: mixer buses, pooled 2D/3D one-shots
│  ├─ graphics.gd            # Graphics: quality presets, automatic quality
│  ├─ fx.gd / items.gd       # Fx: pooled effects and decals; Items: item registry
│  ├─ display.gd             # Display: full screen, resolution, vsync, frame limit
│  ├─ records.gd             # Records: statistics over all runs
│  └─ save_system.gd         # SaveSystem: writes and reads the run, user://saves/
├─ scenes/
│  ├─ main/                  # game.tscn (gameplay root), main_menu.tscn (start), menu_backdrop
│  ├─ player/                # player.tscn, player.gd, camera_rig.gd, player_stats.gd; survivor_model (body), gait (legs), arm_rig (hands), weapon_rig + weapon_clips (guns, reloads)
│  ├─ weapons/               # weapon_holder.gd, hitscan/melee behaviours, fx scenes   (M2)
│  ├─ skills/                # skill effects, sentry gun, throwables, blasts
│  ├─ zombies/               # zombie.tscn, zombie.gd, zombie_ai states, spawner        (M3)
│  ├─ vehicles/              # vehicle (driving, damage, fuel), vehicle_look (springs, wheels, lights, smoke), motor_pool (which cars stand where, gas pumps)
│  ├─ world/                 # town.scn, day_night, weather, street_lights, extraction, helicopter, turret_store, test range
│  │  └─ haunts/             # what moves by itself: wheel, movie screen, crows, phones, swing, bus stop, stranger
│  │  └─ life/               # what lives: dog, deer, rats, swarms, cloth in the wind, chimes, car alarms; life.gd places them at the map's markers
│  ├─ npcs/                  # npc (talk, stare, point, host), ally (fights at the landing zone), npc_model; data in resources/npcs/
│  ├─ jobs/                  # job_board hands out side jobs; one small script per job; waypoint
│  ├─ story/                 # story_line (chapters, pages, endings), radio (queue of spoken lines), banter (what the player says), voice_shelf (fetches recordings in the background), favours + keepsake, journal, page, intro_card
│  ├─ inventory/             # interactable, loot_container, pickup, loot_director, ammo_luck (found rounds fit your guns)
│  ├─ building/              # builder (ghost), structure, door, spikes, structure_model (M5); generator, floodlight and wire fence; chest (a LootContainer nobody restocks)
│  └─ ui/                    # hud and its panels (each draws itself with HudDraw), menus, inventory
├─ scripts/
│  ├─ resources/             # Resource class scripts: WeaponData, ZombieData, ItemData, RecipeData, ...
│  ├─ core/                  # app (scene changes, pausing), run_state (what is saved), ground (nearest walkable spot, quickly), mesh_kit, party, layers
│  └─ components/            # reusable nodes: HealthComponent, Hitbox, NoiseEmitter, ...
├─ resources/                # .tres data: weapons/, zombies/, items/, recipes/, structures/, waves/, boons/, story/ (chapters, notes, favours), voices/, npcs/, motion/ (posture and walk), shops/
├─ assets/                   # materials/, models/, textures/, audio/, fonts/, icons/
├─ tools/                    # check.sh, map builder & editor-side helper scripts
│  └─ town/                  # the town, by script: layout (streets), buildings/homes/shops, outskirts, places, frontier (big places), dressing (clutter), lived_in (yards, camps, story places, animals), litter, land
└─ build/windows/            # export output (M8, git-ignored)
```

## Gameplay scene tree (game.tscn)
```
Game (Node3D, game.gd)                 – picks the map, wires systems together for one play session
├─ DayNight (day_night.gd)             – clock, sun, sky and fog; starts nights and days
├─ Soundscape (soundscape.gd)          – ambience, the constant song and the one for fights
├─ Weather (weather.gd)                – rain, lightning, crows, distant gunfire
├─ Jobs (job_board.gd)                 – side jobs
├─ Story (story_line.gd), Journal      – chapters, radio, pages; what the journal shows
│  ├─ Radio, Banter                    – who speaks when; one voice at a time
│  └─ Favours                          – errands for townspeople; brings the Allies when the helicopter is called
├─ Extraction (extraction.gd)          – landing zone and helicopter after the last wave
├─ World (instanced map scene)
│  ├─ WorldEnvironment / DirectionalLight3D (Sun)
│  ├─ NavigationRegion3D               – (M3) baked navmesh; static geometry lives under it
│  │  └─ Geometry …                    – StaticBody3D buildings, walls, props
│  ├─ LootSpawns / ZombieSpawns        – Marker3D groups                     (M3/M4)
├─ Player (CharacterBody3D, player.gd)
│  ├─ CollisionShape3D (capsule, resized when crouching)
│  ├─ CeilingCheck (ShapeCast3D)       – blocks standing up under obstacles
│  ├─ Model (survivor_model.gd)        – procedural humanoid with procedural animation
│  ├─ Stats (player_stats.gd)          – stamina
│  ├─ CameraRig (camera_rig.gd, top_level, yaw)
│  │  └─ Pitch → CameraMount → Camera3D    – casts its own spheres every frame, rises over the head near walls
│  ├─ WeaponHolder                     – (M2) equips WeaponData, fires via camera ray
│  ├─ Needs / ItemUse / Interactor     – hunger & thirst, timed item use, E key    (M4)
│  ├─ Role (player_role.gd)           – character, levels, perks, skills; everyone asks it for mult(stat)
│  ├─ Builder / Crafter                – ghost placement, crafting queue, tracked recipe  (M5)
│  └─ Shove / Pointer / Gleaner        – push off, mark a spot, pick up ammunition underfoot
├─ Zombies (Node3D)                    – (M3) pooled zombie instances + WaveSpawner, which asks SpawnScout for places out of sight
├─ Structures (Node3D)                 – (M5) player-built structures
├─ HUD (CanvasLayer)                   – crosshair, stamina, health, ammo, compass …
└─ PauseMenu (CanvasLayer, PROCESS_MODE_ALWAYS) → SettingsPanel
```

## Autoloads
| Name | Responsibility |
|---|---|
| `Events` | Signal bus: `noise_emitted(pos, radius, source)`, `player_damaged`, `zombie_killed(data, headshot)`, `hit_confirmed(pos, dmg, headshot, killed)`, `wave_started(n)`, `day_changed(n)`, `structure_destroyed`, … |
| `Settings` | Sensitivity, FOV, invert-Y, damage numbers, volumes, graphics preset; emits `changed`; saves `user://settings.cfg` |
| `Controls` | Single source of default key bindings, applies saved overrides, rebinding API |
| `GameState` | Run stats (kills, days, wave), pause state helper |
| `AudioManager` | Mixer buses with volume settings, pooled one-shot players |
| `Graphics` | Quality presets, automatic quality |
| `Display` | Full screen, resolution, vsync, frame limit |
| `Records` | Lifetime statistics in `user://records.cfg` |
| `Net` | Playing together: hosting, joining, who is there. Its children keep things the same everywhere: `crew` (players), `horde` (zombies), `town` (buildings, dropped items, cars), `plot` (clock, waves, story, jobs, helicopter) |
| `SaveSystem` | Two slots (`run`, `morning`) in `user://saves/`; `run` is also written at dusk and every two minutes. `RunState` gathers the `save_state()` of each system and hands it back to `load_state()` |

## Resources (data)
| Class | Key fields |
|---|---|
| `WeaponData` | id, display_name, kind (HITSCAN/MELEE), damage, headshot_mult, fire_rate, automatic, mag_size, reload_time, spread_hip/ads, recoil (pitch/yaw/recovery), range, ammo_item, noise_radius, stamina_cost (melee) |
| `ZombieData` | id, max_health, walk/run speed, damage, attack_range/rate, stagger_threshold, scale, color, score, structure_damage |
| `ItemData` | id, name, icon, category, weight, max_stack, use effects (heal/food/water/stamina), weapon |
| `LootTable` / `ContainerData` | weighted entries and rolls / container look, slots, search time, restock chance |
| `CharacterData` / `PerkData` / `SkillData` | character: passives, skills, perks, starting kit, looks (an NpcData) / stat changes, condition, habit (a RoleHabit script, like the rage meter) / effect script, cooldown, duration, power, reach |
| `SpecialData` | trick of a special infected: kind, warning, reach, cooldown, power |
| `BoonData` | a find for the rest of the run: rarity, stat changes, how often it stacks |
| `ChapterData` / `NoteData` / `RadioData` | story step: what to do where, radio lines, reward / a page to read / daily radio lines |
| `VoiceSet` / `FavourData` | lines per occasion, answers to the radio, comments on chapters / what somebody lost, where, reward, weapon at the end |
| `RecipeData` | result item, amount, ingredients (item id -> amount), craft_time, order |
| `StructureData` | kind, look, size, max_health, snaps, repair cost, salvage, spike damage |
| `VehicleData` | model, size, axle and track, speed, grip, mass, hull, tank and thirst, seat, roof (turret), lamps, siren, trunk |
| `WaveConfig` | per-wave counts & type weights, spawn rate curve, night multiplier |

## Physics layers
1 World · 2 Player · 3 Zombie · 4 Structure · 5 Hitbox (zombie damage areas) · 6 Interactable · 7 Ragdoll · 8 Ghost (unused) · 9 Trap (spikes, open doors)

## Performance strategy (M3+)
- Parked cars switch their physics off after a second and hide their wheels far away; only the one being driven casts headlight shadows.
- Zombie pool: pre-instance N zombies, recycle on death instead of free/instance.
- AI tick budget: near zombies think every physics frame, mid every 3rd, far every 8th; far zombies skip
  nav path refresh and use straight-line steering. Visibility/LOD: lower-poly mesh + no shadows when far.
- Navmesh baked once (static geometry); structures are not in it: zombies go around or break them on contact.
- Physics interpolation on: simulation at 60 Hz, smooth rendering at any refresh rate.

## Playing together
- ENet over UDP, port 27800–27815. `PortOpener` asks the router for the port (UPnP) and STUN for the outside address; `JoinCode` packs address, port and a check into eight letters; `LanFinder` finds games in the same network.
- **The host decides.** It runs the zombies, the clock, the waves, the story and the jobs; a run without friends is simply a host nobody joined. Guests ask (`Net.town.ask…`, `Net.plot.ask_job`, `Net.loot.claim`), the host does it and tells everybody.
- **Everybody owns their own body**: movement, health, pockets, perks, shots. A hit on a zombie shows at once and is sent to the host, a bite is sent to whoever got bitten.
- Others are `Teammate`s: a `Player` without input that repeats what its owner does (20 times a second). Their skills, bombs and turrets run as ghosts (`Net.as_ghost`): seen and heard, but harmless, because the owner's copy does the damage.
- Zombies are pooled, so an index names them on every computer. Snapshots 12 times a second, 13 bytes each; `ZombieEcho` moves them in between.
- `Party` answers "who is the closest player" for everything that used to know just one.
- A newcomer gets the world as a saved run (`RunState.capture_world`). The host keeps guests' characters in its save, by a token.
- ENet's packet throttle is switched off (`Net._be_patient`): it takes loading the town for a bad line and drops positions for seconds.

## Testing
`tools/check.sh`: imports the project, parse-checks every script, then runs the game headless for a few
hundred frames (plus `tools/smoke_test.gd` that drives the player with simulated input) and fails on any
`SCRIPT ERROR`/`ERROR`. `tools/net_test.sh` starts two copies that play together: the guest does things and asks the host what became of them. Visual checks via Xvfb + software Vulkan screenshots.
