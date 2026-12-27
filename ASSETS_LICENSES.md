# Assets & Licenses

Every third-party asset used by the game is listed here with its source and license.

| Asset | Path | Source | License |
|---|---|---|---|
| Song "BBB" | `assets/audio/jukebox/bbb.mp3` | Supplied by the project's owner as an MP3 (tagged: Big Orca, "Necessary Hate", 2025) | Used with permission: the project's owner states that they own the rights |
| Song "AFFA" | `assets/audio/jukebox/affa.mp3` | Supplied by the project's owner as a WAV, converted to MP3 | Used with permission of the project's owner |
| Song "LopBackGroundMusic" (the game's background music) | `assets/audio/music/town_loop.mp3` (without the silent end and the cover picture) | Supplied by the project's owner as an MP3 | Used with permission of the project's owner |
| MakeHuman base mesh, its shape targets, bone weights | not in the game as such: `tools/art/figures/human.npz`, the starting point of the eight townspeople's bodies in `assets/models/npc_*.res` | github.com/makehumancommunity/makehuman | CC0 1.0 (its base mesh, targets and rigs) |
| Song "WHER TF IS MY BBB" | `assets/audio/jukebox/wher_tf_is_my_bbb.mp3` | Supplied by the project's owner as an MP3 | Used with permission: the project's owner states that they own the rights |

## Original / generated content (no third-party license)
Everything below was made for this game by the scripts named here. Nothing is sampled, scanned or traced, except that seven of the
characters wear the drawings of their own reference sheets, which belong to the owner of the game and were supplied by them.

| Content | Path | Made by |
|---|---|---|
| App icon | `icon.png`, `icon.ico` | `tools/make_app_icon.sh`: photographed from the game's own zombie |
| Affy, Big Moist, Rick, TDOG, BD, Big Bunny Bar, Lapper, This Old Man | `assets/models/npc_*.res`, `assets/textures/characters/` | `tools/art/figures/`, modelled in Blender by script: bodies shaped from the MakeHuman base (see above), clothes sewn and draped, hair grown lock by lock. The faces come from the reference sheets supplied by the owner of the game (`tools/art/heroes/sheets/`), the clothes are painted after them; This Old Man has no sheet. The sheets themselves are not in the game |
| Other characters, weapons, vehicles, furniture, trees | `assets/models/*.res` | `tools/art/characters.py`, `props.py`, `foliage.py` (signed distance sculpting), packed by `tools/bake_models.gd` |
| Gas pump, hydrant, dumpster, sofa | `assets/models/{gas_pump,hydrant,dumpster,sofa}.res`, `tools/art/blender/*.glb` | `tools/art/blender/props.py`, modelled in Blender by script, packed by `tools/bake_glb.gd` |
| Labels on tins and boxes | `assets/textures/goods.png` | `tools/art/textures.py`; plain words, no brands. The letters are drawn with DejaVu Sans Bold (free licence, Bitstream Vera), only the picture is in the game |
| Weeds, ivy, cracks, leaves, stains | `assets/textures/weeds.png`, `marks.png` | `tools/art/textures.py`, placed by `tools/town/overgrowth.gd` |
| Surface, foliage and blood textures | `assets/textures/*` | `tools/art/textures.py` |
| Shaders and materials | `assets/shaders/`, `assets/materials/` | Hand-written |
| Town, navmesh, ground mask, map picture | `scenes/world/town.scn`, `assets/town/*` | `tools/build_town.gd`, `tools/town/` |
| Test range | `scenes/world/test_map.tscn` | `tools/build_test_map.gd` |
| Sky and environment | `assets/environment/*`, `assets/shaders/sky.gdshader` | `tools/make_environment.gd`, hand-written |
| Item models, containers, structures | `scenes/inventory/`, `scenes/building/` | Built in code (`scripts/core/mesh_kit.gd`) |
| Item pictures | `assets/ui/icons/*.png` | `tools/make_icons.gd`, photographed from the models |
| Skill and perk symbols | `assets/ui/glyphs/*.png` | `tools/art/glyphs.py` |
| Character portraits | `assets/ui/characters/*.jpg` | Photographed from our own models (`tools/make_portraits.sh`) |
| UI theme and HUD | `assets/ui/`, `scenes/ui/` | Hand-written; font variations of the engine's default font |
| Ambience loops | `assets/audio/loops/*.ogg` | `tools/art/sounds.py`; the music box, wheel, projector and shop radios `tools/art/world_sounds.py` |
| Bell, phone, swing, wings, failing lamp | `assets/audio/generated/{bell,phone_ring,swing,wings,lamp_out}.wav` | `tools/art/world_sounds.py` |
| Footsteps, zombie voices, night and dawn stings | `assets/audio/generated/{step_*,zombie_*,night_falls,dawn_breaks}.wav` | `tools/art/sounds.py` |
| Weapon, item, building, skill, car and generator sounds | other `assets/audio/generated/*.wav` | `tools/generate_sounds.gd` |
| Voices of Affy, This Old Man, Big Moist, Big Bunny Bar, TDOG, Rick and Lapper; the callers on the phones | `assets/audio/voices/*.wav` | `tools/art/voices.sh`: spoken by the Flite speech synthesizer (BSD-style license), edited with SoX |
| Everything else the eight characters say | `assets/audio/lines/*.ogg` | `tools/art/lines.py`: Flite and SoX as above |
| Dog, deer, rats | `assets/models/{dog_*,deer_*,rat}.res` | `tools/art/animals.py`, baked like the other models |
| Dog, rat and car alarm sounds; flies and wind chimes | `assets/audio/generated/{dog_*,squeak,marker,car_alarm}.wav`, `assets/audio/loops/{flies,chimes}.ogg` | `tools/art/world_sounds.py` |
| Effect textures (bullet hole, flash, smoke) | `autoload/fx.gd`, `scenes/weapons/muzzle_flash.gd` | Generated in code at run time |

Godot Engine is MIT licensed (https://godotengine.org/license). Its default font, Open Sans, is under the SIL Open Font License 1.1.
