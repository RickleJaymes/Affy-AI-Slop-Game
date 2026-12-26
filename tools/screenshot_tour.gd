## Captures screenshots of the running game in the town for visual review.
## Run (needs a display): godot --path . -- --screenshots=<dir>[:name,name...]
extends Node

## name -> [hour, player position, camera yaw (deg), pitch (deg), what to do]
const SHOTS := {
	"shelter": [14.0, Vector3(-179.0, 0.05, 88.6), 40.0, -14.0, ["as:rick"]],
	"shelter_out": [17.5, Vector3(-172.5, 0.05, 90.5), 75.0, -2.0, ["as:moist"]],
	"gate_1": [16.0, Vector3(-20.0, 0.05, 134), -80.0, 2.0, ["as:bunny", "give:club"]],
	"wall": [8.0, Vector3(-60.0, 0.05, 55), 40.0, 0.0, ["as:tdog", "give:spear"]],
	"bow": [15.0, Vector3(-60, 0, 66), 130.0, -2.0, ["as:bd", "give:bow", "aim", "still:2:9", "wait:30"]],
	"spear": [15.0, Vector3(-60, 0, 66), 130.0, -4.0, ["as:affy", "give:spear", "still:1:3", "wait:20"]],
	"sneak": [18.5, Vector3(-60, 0, 66), 130.0, -8.0, ["as:lapper", "give:shiv", "crouch", "still:1:1.4", "wait:24"]],
	"drag": [16.0, Vector3(0, 0.1, 0.4), -90.0, -8.0, ["as:rick", "hud", "still:1:1.2", "drag", "wait:40"]],
	"drag_side": [16.0, Vector3(0, 0.1, 0.4), -90.0, -8.0, ["as:lapper", "hud", "still:1:1.2", "drag", "wait:40", "cam:70:3.2:1.5", "wait:1"]],
	"cam_hip": [16.0, Vector3(0, 0.1, 0.4), -90.0, -2.0, ["as:rick", "wait:20"]],
	"cam_aim": [16.0, Vector3(0, 0.1, 0.4), -90.0, -2.0, ["as:rick", "give:pistol", "aim", "still:1:7", "wait:20"]],
	"cam_settings": [16.0, Vector3(0, 0.1, 0.4), -90.0, -2.0, ["settings:CAMERA"]],
	"behind": [16.0, Vector3(0, 0.1, 0.4), -90.0, -8.0, ["as:rick", "story:crate", "still:1:1.3", "wait:10"]],
	"health": [16.0, Vector3(5, 0.1, 0.4), -90.0, 0.0, ["as:affy", "hud", "health"]],
	"cutscene": [16.0, Vector3(5, 0.1, 0.4), -90.0, 0.0, ["as:affy", "cutscene"]],
	"kill_1": [16.0, Vector3(-60, 0, 66), 130.0, -8.0, ["as:lapper", "give:shiv", "hud", "still:1:1.2", "kill", "wait:9", "cam:70:3.2:1.5", "wait:1"]],
	"kill_2": [16.0, Vector3(-60, 0, 66), 130.0, -8.0, ["as:rick", "hud", "still:1:1.2", "kill", "wait:26", "cam:-60:3.2:1.5", "wait:1"]],
	"fend": [16.0, Vector3(-60, 0, 66), 130.0, -6.0, ["as:bd", "hud", "zombies:1:1.6", "grab", "wait:16", "cam:80:3.4:1.5", "wait:1"]],
	"feed": [16.0, Vector3(-60, 0, 66), 130.0, -8.0, ["as:tdog", "still:1:4:feed", "wait:20"]],
	"stare": [16.0, Vector3(-60, 0, 66), 130.0, -4.0, ["as:tdog", "crouch", "still:3:5", "wait:40"]],
	"street_e": [16.0, Vector3(4, 0.1, 1.5), -90.0, 4.0, ["as:rick", "tower:5", "wait:8"]],
	"street_w": [16.0, Vector3(-10, 0.1, 1.5), 90.0, 4.0, ["as:tdog", "wait:8"]],
	"tower_foot": [16.0, Vector3(176, 0.1, 9), -70.0, 16.0, ["as:bd", "tower:8", "wait:8"]],
	"tower_view": [16.0, Vector3(194, 48.2, -4.2), 90.0, -14.0, ["as:affy", "tower:16", "wait:8"]],
	"tower_stairs": [16.0, Vector3(196.5, 0.2, -5.0), 180.0, 4.0, ["as:affy", "tower:16", "wait:8"]],
	"wall_top": [16.0, Vector3(197.0, 96.2, -4.4), 90.0, -10.0, ["as:affy", "tower:16", "wait:8"]],
	"hide_bin": [16.0, Vector3(-33.5, 0.05, -25.4), 180.0, 0.0, ["as:affy", "hide:0", "zombies:2:5", "wait:6"]],
	"hide_bed": [16.0, Vector3(-41.0, 0.05, -61.6), -40.0, 0.0, ["as:affy", "hide:1", "wait:6"]],
	"feast": [16.0, Vector3(6, 0.1, -3), 60.0, -8.0, ["as:lapper", "feast", "wait:20", "hud", "cam:25:4.2:1.7", "wait:1"]],
	"opening": [16.0, Vector3(5, 0.1, 0.4), -90.0, 12.0, ["as:rick", "hud", "wait:8"]],
	"far_tower": [16.0, Vector3(60, 0.1, 1.0), -90.0, 14.0, ["as:tdog", "tower:16", "hud", "wait:8"]],
	"stage_one": [16.0, Vector3(180, 0.1, 5), -75.0, 10.0, ["as:moist", "story:up_1", "tower:2", "wait:8"]],
	"farm_shade": [16.0, Vector3(-150, 0.1, 80), 60.0, 8.0, ["as:old_man", "hud", "zombies:3:14", "wait:8"]],
	"craft": [13.0, Vector3(-179.0, 0.05, 88.6), 40.0, -14.0, ["as:old_man", "inventory"]],
	"wake": [16.0, Vector3(3.6, 0.1, 12.5), 20.0, -4.0, ["as:rick", "wait:8"]],
	"wall_n": [16.0, Vector3(1.5, 0.05, -160), 0.0, 6.0, ["as:affy", "wait:8"]],
	"wall_near": [16.0, Vector3(60, 0.05, 186), 160.0, 14.0, ["as:old_man", "wait:8"]],
	"wall_s": [16.0, Vector3(-1.5, 0.05, 150), 180.0, 6.0, ["as:bunny", "wait:8"]],
	"store_back": [16.0, Vector3(-45.6, 0.05, -18.0), 25.0, -4.0, ["as:bd", "wait:8"]],
	"way_over": [16.0, Vector3(24, 0.05, -183), -28.0, 14.0, ["as:tdog", "wait:8"]],
	"freezer": [16.0, Vector3(-14.4, 0.05, 16.6), 180.0, -8.0, ["as:lapper", "wait:8"]],
	"says": [16.0, Vector3(3.6, 0.1, 12.5), 20.0, -2.0, ["as:rick", "story:edge", "odd:say", "wait:60"]],
	"says_bd": [16.0, Vector3(3.6, 0.1, 12.5), 200.0, 4.0, ["as:bd", "story:edge", "odd:bd", "wait:50"]],
	"kyle": [16.0, Vector3(-11.4, 0.05, 17.9), 88.0, -8.0, ["as:lapper", "give:spear", "story:taco", "wait:16"]],
	"kyle_close": [16.0, Vector3(3.6, 0.1, 12.5), 20.0, -4.0, ["as:lapper", "special:kyle:0.5:-2.0", "wait:3"]],
	"bricks": [16.0, Vector3(0, 0, 0), 0.0, -4.0, ["as:affy", "story:strip", "odd:seal", "wait:10"]],
	"burst": [16.0, Vector3(0, 0, 0), 0.0, -4.0, ["as:affy", "give:spear", "story:strip", "odd:seal", "odd:burst", "wait:8"]],
	"crate": [16.0, Vector3(3.6, 0.1, 12.5), 20.0, -6.0, ["as:tdog", "story:crate", "odd:crate", "wait:20"]],
	"roof_crate": [16.0, Vector3(-48.2, 0.05, -18.6), -72.0, -2.0, ["as:tdog", "story:drop", "wait:30"]],
	"tally": [16.0, Vector3(-46.8, 0.05, -18.4), 12.0, 2.0, ["as:bunny", "story:tally", "wait:10"]],
	"known": [16.0, Vector3(3.6, 0.1, 12.5), 90.0, -4.0, ["as:bunny", "give:spear", "story:gate_1", "zombies:7:12", "odd:marked", "wait:30"]],
	"wears": [16.0, Vector3(3.6, 0.1, 12.5), 90.0, -4.0, ["as:bunny", "story:gate_1", "odd:wears", "wait:4"]],
	"story_1": [14.0, Vector3(-179.0, 0.05, 88.6), 40.0, -14.0, ["as:affy", "story:0", "wait:10"]],
	"gate_open": [16.0, Vector3(-16.5, 0.05, 133.6), -80.0, 0.0, ["as:bunny", "give:club", "story:gate_1", "gate", "wait:26"]],
	"parts": [17.0, Vector3(3, 0, 12), 0.0, -8.0, ["as:lapper", "give:spear", "story:home", "wait:10"]],
	"lamp": [22.5, Vector3(-179.0, 0.05, 88.6), 40.0, -8.0, ["as:moist", "wait:10"]],
	"gate_night": [22.5, Vector3(-20.0, 0.05, 134), -80.0, 2.0, ["as:bd", "story:gate_1", "wait:10"]],
	"grabbed": [17.0, Vector3(-60, 0, 66), 130.0, -6.0, ["as:lapper", "zombies:3:2", "grab", "wait:12"]],
	"breakables": [13.0, Vector3(-61.2, 0.05, -33.0), 200.0, -18.0, ["as:old_man", "wait:6"]],
	"ping": [21.0, Vector3(-60, 0, 66), 130.0, -4.0, ["as:lapper", "learn:ping", "zombies:9:14", "skill:0", "wait:14"]],
	"bitten": [15.0, Vector3(-60, 0, 66), 130.0, -4.0, ["as:tdog", "sick", "wait:10"]],
	"start": [9.0, Vector3(3.6, 0.1, 12.5), 20.0, -6.0, []],
	"aim": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["aim", "zombies:6:9"]],
	"back": [10.0, Vector3(-5, 0, 3), 200.0, -4.0, ["face:20"]],
	"pistol": [15.0, Vector3(20, 0, -50), -80.0, -3.0, ["slot:1", "aim", "zombies:4:7"]],
	"melee": [17.5, Vector3(-30, 0, 4), 60.0, -8.0, ["slot:2", "swing", "zombies:2:2.2"]],
	"brace": [17.0, Vector3(-30, 0, 4), 80.0, -8.0, ["as:moist", "zombies:5:1.9", "brace", "wait:6"]],
	"shove": [17.0, Vector3(-30, 0, 4), 80.0, -8.0, ["as:moist", "zombies:5:1.7", "brace", "push", "wait:3"]],
	"horde": [22.5, Vector3(4, 0, -6), 0.0, -5.0, ["light", "zombies:26:7", "fire"]],
	"lineup": [11.0, Vector3(0, 0, 14), 0.0, -4.0, ["lineup"]],
	"indoors": [14.0, Vector3(-22.4, 0.05, -9.6), 28.0, -8.0, []],
	"indoors_night": [23.0, Vector3(-19.5, 0.05, -8.4), 45.0, -8.0, ["light", "zombies:3:5"]],
	"house": [12.0, Vector3(-41.0, 0.05, -61.6), -40.0, -12.0, []],
	"dusk": [19.4, Vector3(-6, 0, -3), 88.0, 3.0, []],
	"night": [23.0, Vector3(6, 0, 3), -88.0, 0.0, []],
	"forest": [7.0, Vector3(-92, 0, -46), 10.0, 0.0, []],
	"farm": [16.5, Vector3(-52, 0, 66), 128.0, -4.0, []],
	"build": [13.0, Vector3(-9, 0, 47), 170.0, -10.0, ["base"]],
	"tower": [13.0, Vector3(-13.5, 0, 60.5), -38.0, 2.0, ["tower"]],
	"tower_top": [13.0, Vector3(-9.2, 2.7, 51.6), -30.0, -14.0, ["tower"]],
	"inventory": [13.0, Vector3(-9, 0, 47), 170.0, -10.0, ["loot", "inventory"]],
	"container": [13.0, Vector3(-28.6, 0.05, -13.4), 62.0, -12.0, ["loot", "open"]],
	"map": [13.0, Vector3(3, 0, 12), 0.0, -8.0, ["map"]],
	"pause": [18.5, Vector3(3, 0, 12), 0.0, -8.0, ["pause"]],
	"host": [18.5, Vector3(3, 0, 12), 0.0, -8.0, ["nohelp", "host"]],
	"invite": [18.5, Vector3(3, 0, 12), 0.0, -8.0, ["host", "pause", "invite"]],
	"settings": [18.5, Vector3(3, 0, 12), 0.0, -8.0, ["settings"]],
	"handy": [15.0, Vector3(3, 0, 12), 0.0, -8.0, ["as:moist", "loot", "track:choir_boys", "hurt", "point"]],
	"settings_game": [18.5, Vector3(3, 0, 12), 0.0, -8.0, ["settings:GAME"]],
	"hurt": [18.0, Vector3(3, 0, 12), 0.0, -8.0, ["zombies:5:3", "hurt"]],
	"choose": [9.0, Vector3(3, 0, 12), 0.0, -8.0, ["choose:bunny"]],
	"choose_rick": [9.0, Vector3(3, 0, 12), 0.0, -8.0, ["choose:rick"]],
	"choose_moist": [9.0, Vector3(3, 0, 12), 0.0, -8.0, ["choose:moist"]],
	"perks": [18.5, Vector3(3, 0, 12), 0.0, -8.0, ["as:old_man", "perks"]],
	"armoury": [13.0, Vector3(-9, 0, 47), 170.0, -10.0, ["loot", "inventory", "legends:Weapons"]],
	"chest": [14.0, Vector3(-8.6, 0, 47), 180.0, -14.0, ["loot", "chest"]],
	"stash": [14.0, Vector3(-8.6, 0, 47), 180.0, -14.0, ["loot", "chest:open"]],
	"m4": [13.0, Vector3(-12, 0, 2.6), 75.0, -3.0, ["as:rick", "give:m4", "zombies:8:9", "wait:8"]],
	"aa12": [13.0, Vector3(-12, 0, 2.6), 75.0, -3.0, ["as:moist", "give:aa12", "aim", "zombies:8:9", "wait:8"]],
	"legends": [13.0, Vector3(-9, 0, 47), 170.0, -10.0, ["loot", "inventory", "legends"]],
	"perks_tdog": [18.5, Vector3(3, 0, 12), 0.0, -8.0, ["as:tdog", "perks"]],
	"perks_rick": [18.5, Vector3(3, 0, 12), 0.0, -8.0, ["as:rick", "perks"]],
	"sentry": [18.8, Vector3(4, 0, -6), 0.0, -7.0, ["as:old_man", "skill:0", "zombies:10:7", "wait:16"]],
	"frag": [10.0, Vector3(-12, 0, 2.6), 75.0, -5.0, ["as:moist", "zombies:9:8", "boom:9"]],
	"slam": [17.0, Vector3(-30, 0, 4), 60.0, -12.0, ["as:bunny", "zombies:5:2.4", "skill:0", "wait:3"]],
	"vanish": [15.0, Vector3(20, 0, -50), -80.0, -6.0, ["as:bd", "skill:0", "zombies:4:6", "wait:4"]],
	"reload_rifle": [10.0, Vector3(-9, 0, 47), 170.0, -2.0, ["reel:reload"]],
	"reload_pistol": [10.0, Vector3(-9, 0, 47), 170.0, -2.0, ["slot:1", "reel:reload"]],
	"gun": [10.0, Vector3(-9, 0, 47), 170.0, -2.0, ["as:moist", "gun"]],              # --screenshots=dir:gun:rifle+spas
	"deaths": [10.0, Vector3(-9, 0, 47), 170.0, -2.0, ["deaths"]],
	"boons": [23.0, Vector3(4, 0, -6), 0.0, -3.0, ["as:bd", "finds"]],
	"tree": [12.0, Vector3(4, 0, -6), 0.0, -3.0, ["as:old_man", "tree"]],
	"specials": [16.0, Vector3(4, 0, -6), 0.0, -3.0, ["as:bd", "special:retcher:-2.4:-7", "special:pouncer:2.8:-6", "special:wailer:0.6:-10", "special:gasbag:-4.6:-9", "special:hardcase:4.8:-9", "wait:14"]],
	"jukebox": [13.0, Vector3(-16.2, 0.05, 37.2), 0.0, -8.0, ["jukebox:bbb", "wait:30"]],
	"affa": [13.0, Vector3(-42.4, 0.05, 6.2), 168.0, -8.0, ["jukebox:affa", "wait:30"]],
	"affa_night": [21.5, Vector3(-39.2, 0.05, 4.4), 140.0, -4.0, ["jukebox:affa", "wait:30"]],
	"jukeboxes": [21.5, Vector3(-14.2, 0.05, 39.4), 20.0, -6.0, ["jukebox:wher", "wait:30"]],
	"juke_bbb": [13.0, Vector3(-15.5, 0.05, 33.7), 0.0, -14.0, ["jukebox:bbb", "wait:30"]],
	"juke_wher": [21.5, Vector3(-13.2, 0.05, 33.7), 0.0, -14.0, ["wait:30"]],
	"cafe_floor": [13.0, Vector3(-15.8, 0.05, 40.2), 50.0, 2.0, ["wait:1"]],
	"journal": [13.0, Vector3(3, 0, 12), 0.0, -8.0, ["as:bd", "journal"]],
	"tape": [13.0, Vector3(3, 0, 12), 0.0, -8.0, ["as:bd", "tape"]],
	"page": [13.0, Vector3(3, 0, 12), 0.0, -8.0, ["as:bd", "page"]],
	"ending": [17.0, Vector3(3.6, 0.1, 12.5), 20.0, -6.0, ["as:bd", "ending", "wait:14"]],
	"radio": [9.0, Vector3(3.6, 0.1, 12.5), 20.0, -6.0, ["as:moist", "radio"]],
	"boss": [23.0, Vector3(4, 0, -6), 0.0, 0.0, ["as:old_man", "light", "special:foreman:0.8:-8", "zombies:8:12", "wait:16"]],
	"acid": [16.0, Vector3(-12, 0, 2.6), 75.0, -9.0, ["as:old_man", "special:retcher:0:-9", "wait:34"]],
	"fire": [21.5, Vector3(4, 0, -6), 0.0, -7.0, ["as:moist", "zombies:9:7", "burn", "wait:14"]],
	"lamps": [23.0, Vector3(-30, 0, 4), 80.0, -3.0, ["as:rick", "power", "zombies:14:16", "wait:20"]],
	"potato": [17.0, Vector3(-30, 0, 4), 80.0, -5.0, ["as:tdog", "zombies:12:11", "skill:1", "wait:39"]],
	"wall_right": [12.0, Vector3(4, 0, -6), 0.0, -2.0, ["as:rick", "walls:right", "zombies:8:9", "wait:20"]],
	"wall_corner": [12.0, Vector3(4, 0, -6), 0.0, -2.0, ["as:moist", "walls:right+back", "zombies:8:9", "wait:20"]],
	"wall_closet": [12.0, Vector3(4, 0, -6), 0.0, -8.0, ["as:tdog", "walls:right+back+left+roof", "zombies:8:9", "wait:20", "aim", "wait:10"]],
	"wall_back": [12.0, Vector3(4, 0, -6), 0.0, -2.0, ["as:bd", "walls:back", "zombies:8:9", "aim", "wait:20"]],
	"scope": [12.0, Vector3(4, 0, -6), 0.0, 1.0, ["give:sniper", "aim", "zombies:14:26", "wait:10"]],
	"ads": [12.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:moist", "aim", "zombies:8:9", "wait:8"]],
	"hip": [12.0, Vector3(-12, 0, 2.6), 75.0, -3.0, ["as:bunny", "give:spas", "zombies:8:9", "wait:8"]],
	"walk": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["reel:walk"]],
	"sprint": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["reel:sprint"]],
	"store": [12.0, Vector3(-50.0, 0, 1.0), 165.0, 0.0, []],
	"mast": [8.0, Vector3(-150, 0, -146), 45.0, 10.0, []],
	"swamp": [6.6, Vector3(-154, 0, -40), 70.0, -5.0, []],
	"school": [14.0, Vector3(-30, 0, 124), 160.0, 0.0, []],
	"oak": [17.0, Vector3(-30, 0, -131), 85.0, -3.0, []],
	"mill": [15.0, Vector3(86, 0, -128), -50.0, 0.0, []],
	"rain": [15.0, Vector3(3.6, 0.1, 12.5), 20.0, 0.0, ["rain", "zombies:14:12"]],
	"dark": [23.0, Vector3(6, 0, 3), -88.0, 0.0, ["dark"]],
	"bright": [23.0, Vector3(6, 0, 3), -88.0, 0.0, ["light", "zombies:12:9"]],
	"walk_moist": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:moist", "wait:4"]],
	"aim_moist": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:moist", "aim", "wait:10"]],
	"side_moist": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:moist", "side:loose", "wait:4"]],
	"walk_bunny": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:bunny", "wait:4"]],
	"aim_bunny": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:bunny", "aim", "wait:10"]],
	"side_bunny": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:bunny", "side", "wait:4"]],
	"walk_affy": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:affy", "wait:4"]],
	"aim_affy": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:affy", "aim", "wait:10"]],
	"side_affy": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:affy", "side", "wait:4"]],
	"walk_bd": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:bd", "wait:4"]],
	"aim_bd": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:bd", "aim", "wait:10"]],
	"side_bd": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:bd", "side", "wait:4"]],
	"walk_rick": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:rick", "wait:4"]],
	"aim_rick": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:rick", "aim", "wait:10"]],
	"side_rick": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:rick", "side", "wait:4"]],
	"walk_old_man": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:old_man", "wait:4"]],
	"aim_old_man": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:old_man", "aim", "wait:10"]],
	"side_old_man": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:old_man", "side", "wait:4"]],
	"walk_lapper": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:lapper", "wait:4"]],
	"aim_lapper": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:lapper", "aim", "wait:10"]],
	"side_lapper": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:lapper", "side", "wait:4"]],
	"help_desk": [10.5, Vector3(43.2, 0.1, -2.6), 0.0, -3.0, []],
	"help_desk_night": [22.5, Vector3(42.2, 0.1, -3.2), -8.0, -3.0, []],
	"lapper_drive": [10.5, Vector3(-87.0, 0.1, 109.6), 0.0, -14.0, []],
	"hijack": [17.0, Vector3(-30, 0, 4), 80.0, -5.0, ["as:lapper", "zombies:8:8", "skill:0", "wait:14"]],
	"drone": [17.0, Vector3(-30, 0, 4), 80.0, -3.0, ["as:lapper", "zombies:6:10", "skill:1", "wait:18"]],
	"perks_lapper": [18.5, Vector3(3, 0, 12), 0.0, -8.0, ["as:lapper", "perks"]],
	"legends_page": [18.5, Vector3(3, 0, 12), 0.0, -8.0, ["as:lapper", "perks", "tab:2"]],
	"choose_lapper": [9.0, Vector3(3, 0, 12), 0.0, -8.0, ["choose:lapper"]],
	"walk_tdog": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:tdog", "wait:4"]],
	"aim_tdog": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:tdog", "aim", "wait:10"]],
	"side_tdog": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["as:tdog", "side", "wait:4"]],
	"cars": [11.0, Vector3(3, 0, 12), 0.0, -9.0, ["cars", "wait:10"]],
	"cars_front": [11.0, Vector3(3, 0, -13), 180.0, -9.0, ["cars:180", "wait:10"]],
	"drive": [16.0, Vector3(-60, 0, 1), -90.0, -8.0, ["car:police:0:-3", "enter", "drive:4:0", "zombies:9:11", "drive:7:0.4"]],
	"drive_night": [22.5, Vector3(-30, 0, 1), 90.0, -8.0, ["nohelp", "car:pickup:0:-3", "fit", "enter", "lights", "drive:7:0"]],
	"drive_van": [13.0, Vector3(-60, 0, 1), -90.0, -8.0, ["car:van:0:-3", "enter", "drive:9:-0.3"]],
	"park": [12.0, Vector3(3, 0, 12), 0.0, -10.0, ["car:sedan:-2.6:-3.4", "wait:8"]],
	"wreck": [18.0, Vector3(-60, 0, 1), -90.0, -10.0, ["nohelp", "car:sedan:1:-7", "wreck", "wait:9"]],
	"power": [22.5, Vector3(-60, 0, 0), -90.0, -9.0, ["grid", "zombies:8:13", "wait:12"]],
	"power_day": [12.5, Vector3(-60, 0, 0), -90.0, -9.0, ["grid", "wait:14"]],
	"death": [18.0, Vector3(3, 0, 12), 0.0, -8.0, ["zombies:5:3", "die"]],
}

var argument := ""

var _player: Player
var _game: Node
var _car: Vehicle
var _extra: Array = []      # camera and light of a portrait


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	_game = get_parent()
	_player.input_override = true
	var dir := argument.get_slice(":", 0)
	var wanted: PackedStringArray = argument.get_slice(":", 1).split(",") if ":" in argument else PackedStringArray(SHOTS.keys())
	if OS.has_environment("TOUR_MSAA"):             # slow without a graphics card, but shows edge glitches
		get_viewport().msaa_3d = Viewport.MSAA_4X
	if OS.has_environment("TOUR_QUALITY"):          # 0 Low .. 3 Ultra; a computer without a graphics card picks Medium
		Settings.set_value("quality", float(OS.get_environment("TOUR_QUALITY")), false)
	await _frames(4)
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	for id in wanted:
		var s: Array = SHOTS[id]
		_player.health.invulnerable = true
		_game.clock.running = false
		_game.clock.set_time(1, s[0])
		_place(s[1], s[2], s[3])
		await _frames(2)
		for what: String in s[4]:
			await _do(what)
		await _frames(5)
		get_viewport().get_texture().get_image().save_png(dir.path_join(id + ".png"))
		var shade := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW
		print("%s: shadows %d draws, %d triangles" % [id, RenderingServer.viewport_get_render_info(view, shade, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				RenderingServer.viewport_get_render_info(view, shade, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
		print("%s: %.0f ms to draw, %d draws, %d triangles" % [id, RenderingServer.viewport_get_measured_render_time_gpu(view), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		_reset()
	App.quit(get_tree())


func _do(what: String) -> void:
	var parts := what.split(":")
	var screen := _game.get_node("InventoryScreen") as InventoryScreen
	match parts[0]:
		"as":
			_player.role.choose(CharacterData.find(StringName(parts[1])))
			await _frames(12)
		"give":
			_player.inventory.slots[0] = Items.stack(StringName(parts[1]), 1)
			_player.inventory.slots[0].rounds = 20
			_player.weapons.unequip()
			_player.weapons.equip(0)
			await _frames(14)
		"reel":
			await _reel(parts[1])
		"finds":
			var boons := _player.boons
			for b in BoonData.all().slice(4, 7):
				boons.add(b)
			boons.learn(4)
			boons.hand.assign(BoonData.all().slice(0, 3))
			(_game.get_node("BoonScreen") as BoonScreen).open()
			await _frames(26)
		"journal":
			var tale := get_parent().story as StoryLine
			tale.step = 9
			for id: StringName in [&"clinic", &"police", &"pharmacy", &"school", &"bar", &"taco", &"gas", &"guns"]:
				tale.found[id] = true
			(get_parent().get_node("Journal") as Journal).open(NoteData.all()[5])
		"tape":
			(get_parent().get_node("Journal") as Journal).close()
			(get_parent().get_node("Journal") as Journal).open(NoteData.all()[5], true)
		"page":
			(get_parent().get_node("Journal") as Journal).close()
			(get_parent().get_node("Journal") as Journal).open(NoteData.all()[4], true)
		"radio":
			var tale := get_parent().story as StoryLine
			tale.step = 2
			tale._started = true
			tale._begin(true)
			for n in NoteData.all().slice(0, 6):
				tale.found[n.id] = true
			Events.spoken.emit(Radio.WHO, tale.chapters[1].done_calls[1], 30.0)
		"ending":
			var tale := get_parent().story as StoryLine
			tale.step = tale.chapters.size()
			tale.choices = {&"drop": 0, &"tell": 1 if parts.size() > 1 else 0}
			GameState.wave = 10
			var over := get_parent().find_child("GameOver", true, false)
			if over:
				Engine.time_scale = 20.0             # the way out
				await over._show(true)
				Engine.time_scale = 1.0
		"tree":
			for id: StringName in [&"sharp_rounds", &"matchbook", &"matchbook", &"storm_cloud", &"thick_coat"]:
				_player.boons.add(BoonData.find(id))
			_player.role.add_xp(1900)
			for i in 4:
				_player.role.take_perk(_player.role.data.perks[i])
			(_game.get_node("SkillScreen") as SkillScreen).open()
		"special":
			var face := Basis(Vector3.UP, _player.camera_rig.yaw)
			var z := (_game.get_node("Zombies") as ZombieManager).spawn(load("res://resources/zombies/%s.tres" % parts[1]), _player.global_position + face * Vector3(float(parts[2]), 0, float(parts[3])), true)
			z.special_wait = 0.0
			z.rotation.y = _player.camera_rig.yaw + PI
			if z.data.boss:
				Events.boss_appeared.emit(z)
		"burn":
			var front := Basis(Vector3.UP, _player.camera_rig.yaw) * Vector3(0, 0.5, -7)
			FirePool.light(_game, _player.global_position + front, Items.get_item(&"molotov").thrown)
		"deaths":
			await _death_reel()
		"gun":
			await _gun_reel(argument.get_slice(":", 2), argument.get_slice(":", 3))
		"choose":
			var screen_ := _game.get_node("CharacterSelect")
			Settings.set_value("last_character", parts[1], false)
			screen_.open(_player)
			await _frames(12)
		"tab":
			_game.get_node("SkillScreen").show_page(int(parts[1]))
		"perks":
			_player.role.add_xp(280)
			_player.role.take_perk(_player.role.data.perks[0])
			_player.role.take_perk(PlayerRole.BASICS.perks[0])
			_player.role.legends.assign([&"her_bandage", &"evening_class", &"in_line"])
			_player.role.equip(PlayerRole.LEGENDS.skills[0], 1)
			_game.get_node("SkillScreen").open()
			if argument.get_slice(":", 2).is_valid_int():
				_game.get_node("SkillScreen").show_page(int(argument.get_slice(":", 2)))
		"legends":
			for id: StringName in [&"rifle_parts", &"pistol_parts", &"scrap"]:
				_player.inventory.add(Items.stack(id, 40 if id == &"scrap" else 9))
			(_game.get_node("InventoryScreen").crafting_panel as CraftingPanel)._show_kind(parts[1] if parts.size() > 1 else "Legends")
		"cars":
			var x := -6.0
			for id: StringName in [&"sedan", &"police", &"pickup", &"van"]:
				var car := _put_car(id, Vector3(x, 0, 2.5 if parts.size() == 1 else -2.0), deg_to_rad(28.0 + float(parts[1]) if parts.size() > 1 else 28.0))
				car.set_plow() if id == &"pickup" else car.update_options()
				if id == &"van":
					car.set_turret(100, 20.0)
				x += 3.6
		"car":
			var turn := Basis(Vector3.UP, _player.camera_rig.yaw)
			_put_car(StringName(parts[1]), _player.global_position + turn * Vector3(float(parts[2]), 0, float(parts[3])), _player.camera_rig.yaw)
			await _frames(4)
		"fit":
			_car.set_plow()
			_car.set_turret(150, 20.0)
		"enter":
			_car.enter(_player)
			await _frames(6)
		"lights":
			_car.set_lights(true)
		"drive":
			_car.velocity = -_car.global_basis.z * 13.0
			for i in int(parts[1]):
				Input.action_press("move_forward")
				Input.action_press("move_right" if float(parts[2]) > 0.0 else "move_left", absf(float(parts[2])))
				await _frames(1)
			for a in ["move_forward", "move_left", "move_right"]:
				Input.action_release(a)
		"wreck":
			_car.hurt(9999.0)
			_car._fuse = 0.3
			await _frames(8)
		"host":
			Net.host()
			while Net.door == Net.Door.CHECKING:
				await get_tree().process_frame
		"invite":
			_game.get_node("PauseMenu")._friends_button.pressed.emit()
		"nohelp":
			_game.get_node("HUD/Help").visible = false
			_game.get_node("HUD/Help").set_process(false)
		"grid":
			var root := get_tree().get_first_node_in_group("structure_root")
			var turn := Basis(Vector3.UP, _player.camera_rig.yaw)
			for p: Array in [["wire_fence", -2, -8, 0], ["wire_fence", 0, -8, 0], ["wire_fence", 2, -8, 0], ["generator", -2.4, -4.2, 200], ["floodlight", 2.6, -4.6, 0]]:
				var st := Structure.spawn(root, Items.get_item(p[0]).structure, Transform3D(turn * Basis(Vector3.UP, deg_to_rad(p[3])), _player.global_position + turn * Vector3(p[1], 0, p[2])))
				_extra.append(st)
				if st is GeneratorStructure:
					st.switch(true)
			await _frames(10)
		"jukebox":
			for j: Jukebox in get_tree().get_nodes_in_group("jukebox_player"):
				if j.title == Jukebox.SONGS[parts[1]][0]:
					j.play()
		"side":                                        # how the gun is held, seen from the front
			_player.weapons.combat_timer = 0.0 if parts.size() > 1 else 9.0
			await _frames(12)
			var cam := Camera3D.new()
			cam.fov = 30.0
			_game.add_child(cam)
			var turn := Basis(Vector3.UP, _player.camera_rig.yaw)
			cam.look_at_from_position(_player.global_position + turn * Vector3(-2.6, 1.5, -3.2), _player.global_position + Vector3.UP)
			cam.make_current()
			_extra = [cam]
		"rain":
			for i in 24:
				_game.clock._cover = 0.8
				_game.clock.rain = 1.0
				await _frames(1)
		"dark":
			await _frames(12)
		"story":              # the campaign up to a step, and in front of its place
			var tale := _game.story as StoryLine
			tale.step = int(parts[1]) if parts[1].is_valid_int() else ChapterData.ORDER.find(StringName(parts[1]))
			tale._apply_effects(false)
			tale._drop_spots()
			if tale._way:
				tale._way.queue_free()
			tale.radio.hush()
			tale._started = true
			tale._begin(false)
			if _player.global_position.length() < 1.0:
				var at := tale._way.global_position
				var facing := tale._place(tale.current()).global_basis.z if tale._place(tale.current()) else Vector3.BACK
				_place(NavigationServer3D.map_get_closest_point((_game.get_node("Zombies") as ZombieManager).nav_map, at + facing * 4.5), 0.0, -6.0)
				var to := at - _player.global_position
				_player.camera_rig.yaw = atan2(-to.x, -to.z)
			await _frames(6)
		"odd":
			var town: OddTown = _game.story.odd
			match parts[1]:
				"say":
					_game.story.radio.hush()
					Events.spoken.emit(Radio.WHO, "You're doing better than last time. You used to go for the roof.", 30.0)
				"bd":
					_game.story.radio.hush()
					Events.spoken.emit("BD", "(sign: I COUNTED THE DOORS. THERE WERE NINE.)", 30.0)
				"seal":
					town._seal_one()
					var s: BrickedUp = town.seals[-1]
					_place(s.global_transform * Vector3(0.7, 0.05, 3.2), rad_to_deg(s.global_rotation.y), -5.0)
				"burst":
					town.seals[-1].burst()
				"crate":
					await _frames(60)
					var at: Vector3 = town._fallen[&"crate"].global_position
					_place(at + Vector3(2.2, 0.05, 3.4), 30.0, -14.0)
				"marked":
					town.make(&"marked", [true])
				"wears":
					var z := (_game.get_node("Zombies") as ZombieManager).spawn(load("res://resources/zombies/walker.tres"), _player.global_position + Vector3(-4, 0, 0.6))
					z.pinned = true
					z.rotation.y = -PI * 0.5
					town._load_up(z.index, Items.stack(&"machete", 1).save_state())
		"gate":
			(_game.story as StoryLine)._did()
		"grab":
			for z in (_game.get_node("Zombies") as ZombieManager).alive_zombies().slice(0, 1):
				_player.health.invulnerable = false
				_player.struggle.grab(z)
		"sick":
			_player.health.health = 34.0
			_player.wounds.bleed()
			_player.wounds.infect(60.0)
			_player.health.health_changed.emit(34.0, _player.health.max_health)
		"learn":              # puts a skill on the first key
			_player.role.level = 15
			_player.role.legends.assign([&"nurses_hands", &"walts_whistle"])
			_player.role.equip(_player.role.skills.filter(func(k: SkillData) -> bool: return k.id == parts[1])[0], 0)
		"skill":
			_player.role.use(int(parts[1]))
		"power":
			get_tree().call_group("street_lights", "restore_power")
			await _frames(3)
		"walls":
			_extra.append_array(preload("res://tools/camera_test.gd").build(_game, _player.global_position, _player.camera_rig.yaw, parts[1].split("+")))
		"wait":
			await _frames(int(parts[1]))
		"boom":
			Blast.explode(_player, _player.global_position + Basis(Vector3.UP, _player.camera_rig.yaw) * Vector3(0, 0, -float(parts[1])), 6.5, 170.0)
			await _frames(2)
		"slot":
			_player.weapons.equip(int(parts[1]))
			await _frames(8)
		"aim":
			Input.action_press("aim")
			await _frames(10)
		"face":
			for i in 14:
				_player.model.rotation.y = deg_to_rad(float(parts[1]))
				await _frames(1)
		"brace":
			for z in (_game.get_node("Zombies") as ZombieManager).alive_zombies():
				z.nerve = 0.0
				z.change_state(&"brace")
		"push":
			_player.push_off.push()
		"swing":
			Input.action_press("fire")
			await _frames(4)
		"fire":
			_player.weapons._fire()
			for f in _player.weapons._flashes:
				f._timer = 5.0
		"light":
			_player.flashlight.set_on(true)
		"zombies":
			await _spawn(int(parts[1]), float(parts[2]))
		"still":               # asleep, with their backs to the camera
			var ahead := -_player.camera_rig.global_basis.z * Vector3(1, 0, 1)
			for i in int(parts[1]):
				var z: Zombie = _game.get_node("Zombies").spawn(load("res://resources/zombies/walker.tres"), _player.global_position + ahead.normalized() * (float(parts[2]) + i * 1.5) + ahead.cross(Vector3.UP).normalized() * i * 1.2)
				z.settle(atan2(-ahead.x, -ahead.z), StringName(parts[3]) if parts.size() > 3 else &"idle")
			await _frames(6)
		"drag":
			_player.takedown.grab((_game.get_node("Zombies") as ZombieManager).alive_zombies()[0])
			_player.input_override = true
			Input.action_press("move_back")
		"health":
			var w := _player.wounds
			w.mark("Claw marks", [&"left leg"] as Array[StringName])
			w.mark("Bite", [&"right arm"] as Array[StringName])
			w.mark("Bruises", [&"chest"] as Array[StringName])
			w.marks[2].tended = true
			w.bleed()
			w.infect(58.0)
			_player.needs.water = 18.0
			_player.inventory.add(Items.stack(&"bandage", 2))
			_player.inventory.add(Items.stack(&"antibiotics"))
			screen.on_health = true
			screen.open()
			await _frames(6)
		"cutscene":
			var card := IntroCard.new()
			card.page = 2
			card._since = 60.0
			get_parent().add_child(card)
			await _frames(4)
		"kill":
			_player.takedown.start((_game.get_node("Zombies") as ZombieManager).alive_zombies()[0])
		"hud":                 # off
			(_game.get_node("HUD") as CanvasLayer).visible = false
		"hide":                # into the nearest dumpster or bed
			var best: HideSpot = null
			for n in _game.find_children("*", "Area3D", true, false):
				if n is HideSpot and (n.eyes < 0.5) == (parts[1] == "1") and (best == null or n.global_position.distance_to(_player.global_position) < best.global_position.distance_to(_player.global_position)):
					best = n
			print("hides at ", best.global_position, " in ", best.get_parent())
			best.enter(_player)
		"feast":               # in front of the nearest one that has something to eat
			var spots := get_tree().get_nodes_in_group("zombie_feast")
			spots.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(_player.global_position) < b.global_position.distance_to(_player.global_position))
			var m := spots[0] as Node3D
			var side := -m.global_basis.x.normalized()
			var z: Zombie = _game.get_node("Zombies").spawn(load("res://resources/zombies/walker.tres"), m.global_position + side * 0.75)
			z.settle(atan2(side.x, side.z), &"feed")
			_player.global_position = m.global_position - side * 2.6 + side.cross(Vector3.UP) * 1.6
			_player.reset_physics_interpolation()
			_player.camera_rig.yaw = atan2(-side.x, -side.z)
			_player.camera_rig.snap() if _player.camera_rig.has_method("snap") else null
		"tower":
			Tower.current(get_tree()).set_built(int(parts[1]), false)
		"cam":                 # a camera of its own, so many degrees around the player: angle, distance, height
			var cam := Camera3D.new()
			_game.add_child(cam)
			var out := Vector3(0, 0, float(parts[2])).rotated(Vector3.UP, _player.camera_rig.yaw + deg_to_rad(float(parts[1])))
			cam.global_position = _player.global_position + out + Vector3.UP * float(parts[3])
			cam.look_at(_player.global_position + Vector3.UP * 1.1)
			cam.fov = 45.0
			cam.make_current()
		"crouch":
			Input.action_press("crouch")
			await _frames(4)
			Input.action_release("crouch")
		"lineup":
			var types := ["walker", "walker", "walker", "runner", "tank"]
			for i in types.size():
				var z: Zombie = _game.get_node("Zombies").spawn(load("res://resources/zombies/%s.tres" % types[i]), Vector3(-2.2 + i * 1.15, 0, 9.8))
				z.model._body = z.data.bodies[i % z.data.bodies.size()]
				z.model._mesh.mesh = z.model._body.mesh
				z.rotation.y = PI
				z.change_state(&"idle")
			await _frames(6)
		"base":
			_give_loot()
			var root := get_tree().get_first_node_in_group("structure_root")
			var pieces := [["wood_wall", -3.65, 1.0], ["door", -2.0, 1.0], ["wood_wall", -0.35, 0.45], ["metal_wall", 1.65, 1.0], ["barricade", 3.6, 1.0]]
			for p in pieces:
				var st := Structure.spawn(root, Items.get_item(p[0]).structure, Transform3D(Basis.IDENTITY, Vector3(-9 + p[1], 0, 53)))
				st.health.health = st.data.max_health * p[2]
				st._on_health_changed()
			Structure.spawn(root, Items.get_item(&"spikes").structure, Transform3D(Basis.IDENTITY, Vector3(-8, 0, 50.6)))
			await _frames(4)
		"tower":
			var root := get_tree().get_first_node_in_group("structure_root")
			var at := Vector3(-9, 0, 53)
			for p: Array in [["wood_wall", Vector3(0, 0, 0), 0.0], ["wood_wall", Vector3(2, 0, 0), 0.0], ["metal_wall", Vector3(0, 0, -4), 0.0], ["metal_wall", Vector3(2, 0, -4), 0.0],
					["wood_wall", Vector3(3, 0, -1), PI / 2], ["wood_wall", Vector3(3, 0, -3), PI / 2], ["wood_floor", Vector3(0, 2.4, -1), 0.0], ["wood_floor", Vector3(2, 2.4, -1), 0.0],
					["wood_floor", Vector3(0, 2.4, -3), 0.0], ["wood_floor", Vector3(2, 2.4, -3), 0.0], ["wood_stairs", Vector3(0, 0, 1.6), 0.0], ["turret", Vector3(2.2, 2.55, -0.9), PI],
					["wood_wall", Vector3(2, 2.55, -3.98), 0.0], ["barricade", Vector3(0, 2.55, -3.6), 0.0], ["wood_floor", Vector3(2, 4.95, -2.98), 0.0]]:
				Structure.spawn(root, Items.get_item(p[0]).structure, Transform3D(Basis(Vector3.UP, p[2]), at + p[1]))
			await _frames(4)
		"loot":
			_give_loot()
		"inventory":
			screen.open()
			_player.inventory.add(Items.stack(&"scrap", 60))
			_player.inventory.add(Items.stack(&"wood", 40))
			_player.crafter.enqueue(Items.recipes[0], 3)
			_player.crafter.enqueue(Items.recipes[5], 2)
			screen.crafting_panel.choose(Items.recipes[2])
			screen.crafting_panel.change_amount(1)
		"chest":
			_player.inventory.add(Items.stack(&"scrap", 60))
			var chests: Array[ChestStructure] = []
			for x: float in [-0.9, 0.7]:
				chests.append(Structure.spawn(get_tree().get_first_node_in_group("structure_root"), Items.get_item(&"chest").structure, Transform3D(Basis(Vector3.UP, PI + x * 0.3), Vector3(-9 + x, 0, 49.6))))
			await _frames(4)
			for id: StringName in [&"scrap", &"wood", &"rifle_ammo", &"medkit", &"canned_food", &"turret", &"m4"]:
				chests[1].box.inventory.add(Items.stack(id, 30 if id in [&"scrap", &"wood", &"rifle_ammo"] else 1))
			if parts.size() > 1:
				chests[1].box.open_for(_player)
				await _frames(20)
		"open":
			await _frames(6)
			var box: LootContainer = null
			for c: LootContainer in get_tree().get_nodes_in_group("loot_container"):
				if box == null or c.global_position.distance_to(_player.global_position) < box.global_position.distance_to(_player.global_position):
					box = c
			box.open_for(_player)
			await _frames(4)
		"map":
			var map := _game.get_node_or_null("HUD/BigMap")
			if map:
				map.toggle()
		"pause":
			_game.get_node("PauseMenu").set_paused(true)
		"settings":
			_game.get_node("PauseMenu").set_paused(true)
			_game.get_node("PauseMenu")._show_settings(true)
			if parts.size() > 1:
				_game.get_node("PauseMenu").settings_panel._show_page(parts[1])
		"track":
			_player.inventory.add(Items.stack(&"pistol_parts", 4))
			_player.crafter.track(load("res://resources/recipes/%s.tres" % parts[1]))
		"point":
			_player.pointer.point()
		"hurt", "die":
			_player.health.invulnerable = false
			_player.health.take_damage(DamageInfo.create(78 if parts[0] == "hurt" else 500, DamageInfo.Type.ZOMBIE, _player.global_position, Vector3(1, 0, 0.3), null))
			await _frames(3 if parts[0] == "hurt" else 45)


func _put_car(id: StringName, at: Vector3, yaw: float) -> Vehicle:
	_car = Vehicle.create(VehicleData.find(id), Transform3D(Basis(Vector3.UP, yaw), at), Color(0.42, 0.1, 0.08) if id == &"sedan" else Color(0.14, 0.22, 0.32) if id == &"pickup" else Color(0.62, 0.6, 0.55))
	_car.fuel = 26.0
	_game.add_child(_car)
	_extra.append(_car)
	return _car


## Contact sheet of an animation: the player's view, or from the side for walking.
func _reel(kind: String) -> void:
	_game.get_node("HUD").visible = false
	var frames: Array[Image] = []
	var w := _player.weapons
	if kind == "reload":
		w._stack.rounds = 3
		while w.state != WeaponHolder.State.READY:
			await _frames(1)
		w.start_reload()
		w.set_physics_process(false)
		for i in 12:
			w._state_time = w.reload_time() * (i + 0.6) / 12.0
			await _frames(4)
			frames.append(_crop(0.3, 0.3, 0.6))
		w.set_physics_process(true)
		w.interrupt()
	else:
		var cam := Camera3D.new()
		cam.fov = 40.0
		_game.add_child(cam)
		cam.make_current()
		_extra = [cam]
		Input.action_press("move_forward")
		if kind == "sprint":
			Input.action_press("sprint")
		await _frames(20)
		var side := Basis(Vector3.UP, _player.camera_rig.yaw) * Vector3(-3.2, 0.9, -0.2)
		for i in 12:
			await _frames(1)
			cam.look_at_from_position(_player.get_global_transform_interpolated().origin + side, _player.get_global_transform_interpolated().origin + Vector3.UP * 0.9)
			await RenderingServer.frame_post_draw
			frames.append(_crop(0.45))
		Input.action_release("move_forward")
		Input.action_release("sprint")
	var size := frames[0].get_size()
	var sheet := Image.create(size.x * 6, size.y * 2, false, Image.FORMAT_RGB8)
	for i in frames.size():
		frames[i].convert(Image.FORMAT_RGB8)
		sheet.blit_rect(frames[i], Rect2i(Vector2i.ZERO, size), Vector2i(i % 6 * size.x, i / 6 * size.y))
	sheet.save_png(argument.get_slice(":", 0).path_join("reel_%s_%s.png" % [kind, w.current.id]))


## Every pose of the named weapons ("a+b") from the front left: carried, aimed, then the whole reload.
func _gun_reel(ids: String, who: String) -> void:
	if who:
		for c in CharacterData.all():
			if c.id == who:
				_player.role.choose(c)
	_game.get_node("HUD").visible = false
	var w := _player.weapons
	var cam := Camera3D.new()
	cam.fov = 36.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_studio(cam)
	for id: String in ids.split("+"):
		w.unequip()
		_player.inventory.slots[0] = Items.stack(StringName(id), 1)
		w.equip(0)
		var data := w.current
		if data.ammo_type:
			_player.inventory.add(Items.stack(data.ammo_type, 100))
		while w.state != WeaponHolder.State.READY:
			await _frames(1)
		var frames: Array[Image] = []
		await _snap(cam, frames, 6)
		if data.is_melee():
			for swing in data.swings:
				w.swing_clip = swing
				w.state = WeaponHolder.State.SWINGING
				w.set_physics_process(false)
				for i in 5:
					w._state_time = w.swing_time() * (0.12 + i * 0.17)
					await _snap(cam, frames, 2)
				w.set_physics_process(true)
			w.state = WeaponHolder.State.READY
		else:
			Input.action_press("aim")
			await _snap(cam, frames, 12)
			cam.fov = 30.0
			await _snap(cam, frames, 2, Vector3(1.7, 1.55, 0.35))
			cam.fov = 36.0
			Input.action_release("aim")
			w._stack.rounds = 0
			w.start_reload()
			w.set_physics_process(false)
			var clips: Array = WeaponData.RELOADS[data.reload]
			if data.cycle:
				clips = clips + [data.cycle]
			for c: StringName in clips:
				var each := 9 if clips.size() == 1 else (6 if c == clips[clips.size() / 2 if clips.size() == 3 else 1 if clips.size() == 4 else 0] else 2)
				w._play_clip(c, 1.0)
				for i in each:
					w._clip_time = (i + 0.5) / each
					await _snap(cam, frames, 8 if i == 0 else 3)
			w.set_physics_process(true)
			w.interrupt()
			w.clip = &""
		var size := frames[0].get_size()
		var rows := ceili(frames.size() / 6.0)
		var sheet := Image.create(size.x * 6, size.y * rows, false, Image.FORMAT_RGB8)
		for i in frames.size():
			frames[i].convert(Image.FORMAT_RGB8)
			sheet.blit_rect(frames[i], Rect2i(Vector2i.ZERO, size), Vector2i(i % 6 * size.x, i / 6 * size.y))
		sheet.save_png(argument.get_slice(":", 0).path_join("gun_%s_%s.png" % [who, id]))


## Ten kinds of killing blow, one row each, filmed from the side.
func _death_reel() -> void:
	_game.get_node("HUD").visible = false
	_player.model_hidden = true
	var cam := Camera3D.new()
	cam.fov = 32.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_studio(cam)
	(_game.get_node("Zombies") as Node3D).visible = true
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	(ground.mesh as PlaneMesh).size = Vector2(40, 40)
	ground.material_override = StandardMaterial3D.new()
	(ground.material_override as StandardMaterial3D).albedo_color = Color(0.2, 0.2, 0.19)
	_game.add_child(ground)
	_extra.append(ground)
	var blows := [["head", DamageInfo.Type.BULLET, 90.0, 4.0], ["head", DamageInfo.Type.BULLET, 400.0, 9.0], ["chest", DamageInfo.Type.BULLET, 40.0, 4.0], ["chest", DamageInfo.Type.BULLET, 40.0, 4.0],
			["chest", DamageInfo.Type.BULLET, 90.0, 7.0], ["legs", DamageInfo.Type.BULLET, 40.0, 4.0], ["chest", DamageInfo.Type.MELEE, 165.0, 14.0], ["chest", DamageInfo.Type.EXPLOSION, 200.0, 0.0]]
	var data := load("res://resources/zombies/walker.tres") as ZombieData
	var rows: Array[Image] = []
	var face := Basis(Vector3.UP, _player.camera_rig.yaw)
	var center := _player.global_position + face * Vector3(0, 0, -6)
	cam.position = center + face * Vector3(3.9, 1.5, 1.0)
	cam.look_at(center + face * Vector3(0, 0.6, -0.6))
	cam.make_current()
	for b: Array in blows:
		var z := (_game.get_node("Zombies") as ZombieManager).spawn(data, center)
		z.rotation.y = _player.camera_rig.yaw + PI
		z.reset_physics_interpolation()
		z.model.set_lod(ZombieModel.Lod.FULL)
		await _frames(4)
		ground.global_position = z.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(z.global_position + Vector3.UP, z.global_position + Vector3.DOWN * 2, Layers.WORLD)).position
		var up: float = {"head": 1.65, "chest": 1.2, "legs": 0.4}[b[0]]
		var info := DamageInfo.create(b[2], b[1], z.global_position + Vector3.UP * up, face * Vector3(randf_range(-0.3, 0.3), 0, -1), _player)
		info.impulse = b[3]
		info.is_headshot = b[0] == "head"
		z.health.health = 1.0
		z.health.take_damage(info)
		for i in 7:
			await _frames([1, 3, 3, 4, 5, 8, 20][i])
			await RenderingServer.frame_post_draw
			rows.append(get_viewport().get_texture().get_image())
		z.release()
	var size := rows[0].get_size() / 2
	var sheet := Image.create(size.x * 7, size.y * blows.size(), false, Image.FORMAT_RGB8)
	for i in rows.size():
		rows[i].convert(Image.FORMAT_RGB8)
		rows[i].resize(size.x, size.y)
		sheet.blit_rect(rows[i], Rect2i(Vector2i.ZERO, size), Vector2i(i % 7 * size.x, i / 7 * size.y))
	sheet.save_png(argument.get_slice(":", 0).path_join("reel_deaths.png"))


## Plain backdrop and lights instead of the town: quick to draw and easy to judge.
func _studio(cam: Camera3D) -> void:
	for n in _game.get_children():
		if n is Node3D and n != _player:
			n.visible = false
	cam.environment = Environment.new()
	cam.environment.background_mode = Environment.BG_COLOR
	cam.environment.background_color = Color(0.32, 0.34, 0.36)
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color(0.8, 0.85, 0.95)
	cam.environment.ambient_light_energy = 0.7
	cam.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	_game.add_child(cam)
	_extra = [cam]
	for e: Array in [[Vector3(-0.7, -0.75, 0), 1.6], [Vector3(-0.3, 2.4, 0), 0.7]]:
		var sun := DirectionalLight3D.new()
		sun.rotation = Vector3(e[0].x, e[0].y + _player.camera_rig.yaw + PI, 0)
		sun.light_energy = e[1]
		_game.add_child(sun)
		_extra.append(sun)


func _snap(cam: Camera3D, into: Array[Image], wait: int, from := Vector3(-1.35, 1.6, -1.75)) -> void:
	await _frames(wait)
	var at := _player.get_global_transform_interpolated().origin
	var face := Basis(Vector3.UP, _player.camera_rig.yaw)
	cam.look_at_from_position(at + face * from, at + face * Vector3(0, 1.28, -0.25))
	cam.make_current()
	if argument.ends_with(":close"):               # both hands from nearby instead
		cam.fov = 20.0
		var rig := _player.model.weapon
		for i in 2:
			var hand: Vector3 = rig.mounts[0].get_parent().global_transform * rig._in_hand[i].origin
			cam.look_at_from_position(hand + face * (Vector3(1.0, 0.35, -0.75) if i else Vector3(-1.0, 0.25, -0.75)), hand)
			await RenderingServer.frame_post_draw
			into.append(_crop(0.5, 0.05, 0.95))
		return
	await RenderingServer.frame_post_draw
	into.append(_crop(0.5, 0.05, 0.95))


func _crop(share: float, top := 0.0, bottom := 1.0) -> Image:
	var img := get_viewport().get_texture().get_image()
	var s := img.get_size()
	return img.get_region(Rect2i(int(s.x * (0.5 - share * 0.62)), int(s.y * top), int(s.x * share), int(s.y * (bottom - top))))


func _spawn(count: int, closest: float) -> void:
	seed(5)
	var ahead := Basis(Vector3.UP, _player.camera_rig.yaw)
	var manager := _game.get_node("Zombies") as ZombieManager
	for i in count:
		var kind: String = "tank" if i == 9 else ("runner" if i % 5 == 3 else "walker")
		var at := _player.global_position + ahead * Vector3(randf_range(-3.0, 3.0) * (1 + i * 0.09), 0, -closest - i * 0.65)
		var z := manager.spawn(load("res://resources/zombies/%s.tres" % kind), at, true)
		z.rotation.y = _player.camera_rig.yaw + PI
	await _frames(9)


func _give_loot() -> void:
	for id: StringName in [&"scrap", &"wood", &"medkit", &"energy_bar", &"soda", &"bat", &"wood_wall", &"spikes"]:
		_player.pick_up(Items.stack(id, 14 if id in [&"scrap", &"wood"] else 1))


func _reset() -> void:
	if _player.vehicle:
		_player.vehicle.leave()
	for n: Node in _extra:
		n.queue_free()
	_extra.clear()
	_game.get_node("HUD").visible = true
	_player.model_hidden = false
	_player.camera_rig.camera.make_current()
	for a in ["aim", "fire", "move_back"]:
		Input.action_release(a)
	_game.get_node("Zombies").despawn_all()
	_player.flashlight.set_on(false)
	for f in _player.weapons._flashes:
		f._timer = 0.0
	_player.weapons.equip(0)
	(_game.get_node("InventoryScreen") as InventoryScreen).close()
	(_game.get_node("SkillScreen") as SkillScreen).close()
	if get_tree().paused:
		_game.get_node("PauseMenu").set_paused(false)


func _place(pos: Vector3, yaw_deg: float, pitch_deg: float) -> void:
	_player.global_position = pos
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	_player.camera_rig.yaw = deg_to_rad(yaw_deg)
	_player.camera_rig.pitch = deg_to_rad(pitch_deg)
	_player.camera_rig.global_position = pos + Vector3.UP * 1.55
	_player.model.rotation.y = deg_to_rad(yaw_deg)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
