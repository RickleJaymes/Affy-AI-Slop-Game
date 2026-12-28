# AFFY AI SLOP

A third-person zombie survival game made with Godot 4.8 (GDScript).
You wake up on Main Street with a bandage. There is a wall around the town that wasn't there yesterday, ninety-six metres high, it is four o'clock, and it stays four o'clock.
The dead are stronger than you. Sneak, scavenge every can, make a spear out of a broken table, work your way through nine walled parts of town, and build a tower up the wall, stage by stage, until you can look over it.

## Play
Unzip `AFFY-AI-SLOP-<version>.zip` and start `AFFY AI SLOP.exe`. It needs 64-bit Windows 10 or 11 and nothing installed.
The first start may show "Windows protected your PC", since the game isn't signed: More info > Run anyway.
Tips and troubleshooting are in `release/README.txt`, which is also in the zip.

### With friends
Up to eight play together. One of them hosts (PLAY WITH FRIENDS > HOST), the others type the **join code** (or an IP address). No account, no VPN: the game
opens the port on the host's router by itself with UPnP. If that can't work, because the provider puts many homes behind one address (CGNAT) for example, both games meet halfway: they find each other
through public message boards (MQTT), where only their two addresses are left, encrypted with the join code, and then connect directly. Games in the same house are found without a code.
Zombies, loot, buildings, story, jukebox and voices are the same for everybody.

**Relay.** If nothing else gets through, the host can go through [playit.gg](https://playit.gg): install its free program, make a tunnel (type UDP, local port 27800), type the tunnel's
address under PLAY WITH FRIENDS > RELAY HOST, and host. INVITE FRIENDS then shows a relay code. Friends need nothing but the game and that code.

What has been done, known issues and design decisions: `PROGRESS.md`. How it is put together: `ARCHITECTURE.md`.

## Story
Thirty-seven steps, from the first can to the top of the wall, told in text boxes, by pages lying around, and by somebody without a face who has done this with you before. Six pieces of a way over
are spread over the town, one behind each gate. Between them the tower at the end of Main Street has to grow: wood, scrap and nails, carried there and hammered in while they listen. The journal (J) keeps track. The characters swear. Works alone, too.

## How it plays
- **Slow, until they are close.** Ten to twenty of them are in each part of town, in small groups where the loot is, and noise brings the ones nearby. You can outwalk every one, but within a few steps they lunge. One is a fight you can win with good timing, two are a real risk, three are a reason to run. The one that gets hold of you kills you unless you hammer yourself free, stab it, or a friend hits it.
- **No safe car roofs.** They don't climb and they don't open doors. They grab your legs, and a crowd rocks the car until you fall. Only two roofs in town have a ladder.
- **Sneaking.** Sun, lamps, standing up and moving fast give you away. Shade, dark rooms, crouching and pressing up against something hide you. They hear you by the ground you walk on: grass is quiet, boards creak, metal rings, broken glass crunches even when you creep, and walls swallow small sounds. Corners make them lose you, a thrown can sends them away, bins and beds hide you.
- **Unseen.** Quiet kills, searches and getaways build a streak that makes you learn faster, until something hits you. Three small goals are always open, and every third one done teaches you something.
- **An empty screen.** Your health and nothing else. What matters right now comes up for a moment (or everything all the time: Settings > Game > Everything on the screen).
- **Quiet kills.** Only on one that has no idea, from close behind: F takes hold, and F again when the hand is on the mark. Bare hands need two of those, a blade one. Too early or too late, and it is loose and knows. Straight behind it and crouched you have the most time. E drags it round a corner first. Hammering, breaking furniture, cars and guns carry far.
- **Nothing is lying around.** Food, bullets and guns are rare. Take furniture apart for wood, make spears, clubs and bows. They wear out. Water has to be boiled.
- **Things happen.** Crates fall out of nothing. Every morning a doorway is bricked shut. A shelf asks for something at night. Every fifth day they all know where you are. Your gear may walk off on one of them.

## Characters
Kills, quiet kills, searches and steps of the story give levels, and levels give perks: 14 for each of them and more for everybody. Seven **legends** can't be bought: the story hands them out, to everybody in the game.

| Who | Known for |
|---|---|
| **Affy** | Takes things apart faster and gets more out of them; a noisemaker, his last gas can, and duct tape for what breaks |
| **BD** | Seen later, heard less, kills quietly and fast |
| **Big Bunny Bar** | Breaks free of a grip, shoves harder, and doesn't go down |
| **TDOG** | Food and medicine do more in his hands; infection takes longer |
| **Rick** | Finds more and better things, creeps 60% faster, and opens everything without a sound |
| **This Old Man** | What he builds holds; foot snares, and he shores up walls |
| **Lapper** | Knows where they are and tells everybody; friends around him are quieter |
| **Big Moist** | Steady hands, saves ammunition. Can be played once somebody has been over the wall |

## Run from source
1. Install Godot **4.8 stable** (standard build, not .NET).
2. Open `project.godot` in the editor and press **F5**, or run `godot --path .` from this folder.

## Controls
WASD move · Shift sprint · C/Ctrl crouch · Space jump · LMB fire/swing · RMB aim · R reload · F shove (behind one: take hold, F again on the mark: quiet kill, E: drag it away) · Q throw something · Z patch yourself up · B mark a spot ·
1-8 quick use · E interact/search (hold at furniture: take it apart) · Tab backpack, crafting and health · G / V skills · K level and perks ·
T flashlight · M map · J journal · H (or X while aiming) swap shoulder ·
Esc pause · F1 show controls · F11 full screen. All keys can be changed in Settings > Controls.

The game saves every morning, at dusk, every two minutes and when you leave. Whoever dies goes on from the last morning.

Backpack: SORT tidies the bag, Shift+click moves things to and from the quick bar, "Store matching" puts away what a container already holds,
and TRACK keeps a recipe's missing parts on the screen. Ammunition for your guns is picked up by walking over it.

Building: craft a kit (Tab), use it from the quick bar, LMB place, R rotate, RMB cancel.
Building upwards: a Wooden Floor joins on to the top of walls, a Wooden Staircase leads up, more goes on top. What holds nothing up any more comes down.
At a structure (your own or a friend's): hold F repair, hold X dismantle, E open/close a door.

Cars are wrecks: cover, and something to search. The pumps at GAS still fill a can.
A generator (E on/off, hold R gas) powers floodlights and wire fences within 16 m; a can keeps it going for over twenty minutes.

A chest (wood and scrap, page BUILD) holds thirty stacks for you and your friends. The town's own containers get restocked, a chest never is: what is in it stays in it.

## Development
- `tools/check.sh` — import, load-check every script, run the automated play tests (headless, ~9 min).
- `tools/net_test.sh people|horde|world|homes|finds|plot|story|three|cost` — two copies of the game host, join and play together on this computer; `door` tests join codes and port opening against a pretend router, `relay` hosting through a pretend playit.gg.
- `godot --headless --fixed-fps 60 --path . -- --zombie-bench=60` — CPU cost of a 60-zombie horde.
- `godot --headless --path . --script tools/build_test_map.gd` — regenerate the test range.
- `python3 tools/story/campaign.py`, `people.py`, `voices.py` — write the campaign, the characters' skills and what they say into `resources/`.
- `tools/build_town.sh` — rebuild the town after changing `tools/town/`.
- `tools/make_portraits.sh` — photograph the characters again for the choice screen (needs a display).
- `cd tools/art && python3 -m figures.build <name>` — model, dress and paint one of the eight townspeople in Blender (needs `pip install bpy meshoptimizer xatlas numba scipy pillow`; 2–4 min each, longer the first time because the clothes have to fall; `python3 -m figures.sew <name> <garments>` does that part on several cores), then import and `godot --headless --path . --script tools/bake_models.gd -- npc_<name>`.
- `godot --path . res://tools/reel.tscn -- <out.png> <character> <motions>` — contact sheet of walks and reloads (needs a display).
- `python3 tools/art/world_sounds.py` — redo the music box, radios, bell and phones.
- `sh tools/art/voices.sh` — redo the townspeople's voices (needs `flite` and `sox`).
- `python3 tools/art/lines.py` — speak the lines of the eight characters that are missing (needs `flite` and `sox`); the words are in `resources/voices/`.
- `tools/make_icons.sh` — redo the item pictures after adding an item (needs a display).
- `python3 tools/art/<script>.py` — rebuild models, textures, sounds (needs numpy, scipy, pillow, meshoptimizer, soundfile).
- `godot --path . -- --screenshots=/some/dir` — capture a screenshot tour (needs a display).
- `godot --headless --path . --script tools/generate_sounds.gd` — regenerate weapon and item sounds.
- `tools/make_app_icon.sh` — redo the app icon (needs a display and pillow).

## Windows build
1. Install Godot 4.8 with its export templates (Editor > Manage Export Templates), and Python 3.
2. Run `tools/export_windows.sh`. It takes about eight minutes, and needs git, g++ and
   `pip install zstandard deflate numpy scipy numba pillow`.

That writes `build/windows/AFFY AI SLOP.exe`: one file with everything in it, no installer, no extra DLLs. The script checks
that, plays the packed game's tests, and then makes `build/AFFY-AI-SLOP-<version>.zip` for players, 
(`tools/squeeze.py` packs textures and models tighter in a copy of the project). For a new version, change the number in
`project.godot` and `export_presets.cfg`. Settings and saves are kept in `%APPDATA%\Godot\app_userdata\AFFY AI SLOP`.
