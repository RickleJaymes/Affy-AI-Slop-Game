# AFFY AI SLOP

A third-person zombie survival game made with Godot 4.8 (GDScript).
Scavenge a dead town by day, fortify, and hold out against a bigger horde every night.
Last ten nights and a helicopter can get you out. Find out what happened to your sister, if you dare. Whatever you do, don't look at the wheel.

## Play
Unzip `AFFY-AI-SLOP-<version>.zip` and start `AFFY AI SLOP.exe`. It needs 64-bit Windows 10 or 11 and nothing installed.
The first start may show "Windows protected your PC", since the game isn't signed: More info > Run anyway.
Tips and troubleshooting are in `release/README.txt`, which is also in the zip.

### With friends
Up to eight play together. One of them hosts (PLAY WITH FRIENDS > HOST), the others type the **join code** (or an IP address). No account, no VPN: the game
opens the port on the host's router by itself with UPnP. If that can't work, because the provider puts many homes behind one address (CGNAT) for example, both games meet halfway: they find each other
through public message boards (MQTT), where only their two addresses are left, encrypted with the join code, and then connect directly. Games in the same house are found without a code.
Zombies, loot, buildings, story, jukebox and voices are the same for everybody. Nights are five times as big as they once were alone, six times for two, seven for three, and so on.

What has been done, known issues and design decisions: `PROGRESS.md`. How it is put together: `ARCHITECTURE.md`.

## Story
Twelve chapters, told by the voice on the radio, by pages and by the tapes your sister left behind. Everybody in town has lost something; bring it back, and they
will stand next to you when the helicopter comes. The journal (J) keeps track. The characters swear.

## Characters
Everybody in town can be played, and you can still meet them (or yourself) out there. Kills, searches and survived nights give levels, levels give perks: 21 for each of them and 21 for everybody, many of those for carrying more. 22 **legends** (three of them skills) can't be bought: the story, favours and side jobs hand them out, to everybody in the game.
Everybody starts with one gun, ammunition for it, three bandages and a med kit.

| Who | Known for |
|---|---|
| **Big Moist** | Only Child Rage: getting hurt and killing make him angry; a full meter is 50% more gun damage and less pain |
| **Big Bunny Bar** | Big Bunny Energy: 75 more health, a quarter less damage and wounds that close by themselves; her Thump clears the room |
| **Affy** | I Know What's Wrong With It: crafts and repairs faster, finds more in everything |
| **BD** | Not a Word: hard to see, hard to hear, and his stare stops the dead |
| **Rick** | Get Out the Jam: seven seconds of running straight through the crowd, again and again |
| **This Old Man** | Old Hands: crafts 75% faster, turrets and sentry guns hit 40% harder |
| **TDOG** | Second Plate: every tenth kill feeds, heals and reloads him; carries 25 kg more, and cooks for the dead too |
| **Lapper** | Root Access: hacks the dead so they fight for him, then crash; brings a drone, a firewall and Ctrl+Z, and makes everybody near him better |

## Legendary guns
Nine guns can't be found, only made (Tab, page LEGENDS or WEAPONS): two from pistol parts, five from rifle parts (the M4A1, the LMG and both full-auto shotguns among them), two from sniper parts. The parts are all over town, and a spare pistol or rifle
can be taken apart for some. Each of these guns does something no other does.

## Run from source
1. Install Godot **4.8 stable** (standard build, not .NET).
2. Open `project.godot` in the editor and press **F5**, or run `godot --path .` from this folder.

## Controls
WASD move · Shift sprint · C/Ctrl crouch · Space jump · LMB fire/swing · RMB aim · R reload · F shove · Z patch yourself up · B mark a spot ·
1-8 quick use · E interact/search · Tab inventory and crafting · G / V skills · K level and perks ·
T flashlight · M map · J journal · Q (or X while aiming) swap shoulder · hold N skip the wait ·
Esc pause · F1 show controls · F11 full screen. All keys can be changed in Settings > Controls.

The game saves every morning, at dusk, every two minutes and when you leave. Whoever dies goes on from the last morning.

Backpack: SORT tidies the bag, Shift+click moves things to and from the quick bar, "Store matching" puts away what a container already holds,
and TRACK keeps a recipe's missing parts on the screen. Ammunition for your guns is picked up by walking over it.

Building: craft a kit (Tab), use it from the quick bar, LMB place, R rotate, RMB cancel.
Building upwards: a Wooden Floor joins on to the top of walls, a Wooden Staircase leads up, more goes on top. What holds nothing up any more comes down.
At a structure (your own or a friend's): hold F repair, hold X dismantle, E open/close a door.

Cars: E get in/out, WASD drive, Space handbrake, H horn or siren, T headlights. Next to one: hold R pour in gas, hold F repair, hold X fit a ram, then a roof turret.
A generator (E on/off, hold R gas) powers floodlights and wire fences within 16 m; a can keeps it going for over twenty minutes.

A chest (wood and scrap, page BUILD) holds thirty stacks for you and your friends. The town's own containers get restocked, a chest never is: what is in it stays in it.

## Development
- `tools/check.sh` — import, load-check every script, run the automated play tests (headless, ~9 min).
- `tools/net_test.sh people|horde|world|homes|plot|three|cost` — two copies of the game host, join and play together on this computer; `door` tests join codes and port opening against a pretend router.
- `godot --headless --fixed-fps 60 --path . -- --zombie-bench=60` — CPU cost of a 60-zombie horde.
- `godot --headless --path . --script tools/build_test_map.gd` — regenerate the test range.
- `tools/build_town.sh` — rebuild the town after changing `tools/town/`.
- `tools/make_portraits.sh` — photograph the characters again for the choice screen (needs a display).
- `cd tools/art && python3 -m figures.build <name>` — model, dress and paint one of the eight townspeople in Blender (needs `pip install bpy meshoptimizer xatlas numba scipy pillow`; 2–4 min each, longer the first time because the clothes have to fall; `python3 -m figures.sew <name> <garments>` does that part on several cores), then import and `godot --headless --path . --script tools/bake_models.gd -- npc_<name>`.
- `godot --path . res://tools/reel.tscn -- <out.png> <character> <motions>` — contact sheet of walks and reloads (needs a display).
- `python3 tools/art/world_sounds.py` — redo the music box, radios, bell and phones.
- `sh tools/art/voices.sh` — redo the townspeople's voices (needs `flite` and `sox`).
- `python3 tools/art/lines.py` — speak the lines of the eight characters that are missing (needs `flite` and `sox`); the words are in `resources/voices/`.
- `python3 tools/art/radio.py` — speak the radio lines of the story that are missing (needs `flite` and `sox`).
- `tools/make_icons.sh` — redo the item pictures after adding an item (needs a display).
- `python3 tools/art/<script>.py` — rebuild models, textures, sounds (needs numpy, scipy, pillow, meshoptimizer, soundfile).
- `godot --path . -- --screenshots=/some/dir` — capture a screenshot tour (needs a display).
- `godot --headless --path . --script tools/generate_sounds.gd` — regenerate weapon and item sounds.
- `godot --headless --fixed-fps 60 --path . -- --character=moist --play-test=1-10:70` — a bot plays all ten nights and flies out
  (70 seconds per night; leave out `:70` for real length).
- `tools/make_app_icon.sh` — redo the app icon (needs a display and pillow).

## Windows build
1. Install Godot 4.8 with its export templates (Editor > Manage Export Templates), and Python 3.
2. Run `tools/export_windows.sh`. It takes about eight minutes, and needs git, g++ and
   `pip install zstandard deflate numpy scipy numba pillow`.

That writes `build/windows/AFFY AI SLOP.exe`: one file with everything in it, no installer, no extra DLLs. The script checks
that, plays the packed game's tests, and then makes `build/AFFY-AI-SLOP-<version>.zip` for players, which has to stay under 100 MB
(`tools/squeeze.py` packs textures and models tighter in a copy of the project). For a new version, change the number in
`project.godot` and `export_presets.cfg`. Settings and saves are kept in `%APPDATA%\Godot\app_userdata\AFFY AI SLOP`.
