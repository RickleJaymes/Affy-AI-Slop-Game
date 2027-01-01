## Pictures of the menus, the Yard and the panels. xvfb-run godot --path . res://tools/ui_shots.tscn -- <prefix> [steps]
extends Node

var out := ""
var steps := "main,friends,settings,access,keys,yard,yard2,yard3,yard4,yard5,bench,board,mirror,radio,paper,results,pause"


func _enter_tree() -> void:
	Game.testing = true


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	if a.size() > 1:
		steps = a[1]
	var m: Node = (load("res://src/main.tscn") as PackedScene).instantiate()
	add_child(m)
	await m.show_menu()
	for s: String in steps.split(","):
		await _step(m, s)
		await get_tree().create_timer(3.2 if s.begins_with("yard") else 0.7, true, false, true).timeout
		get_viewport().get_texture().get_image().save_png(out + s + ".png")
	get_tree().paused = false
	Sound.stop_all()
	get_tree().quit()


func _yard(m: Node) -> void:
	if Game.world == null or Game.world.level == null or not Game.world.level is Base:
		Game.start()
		await Game.level_changed
		await get_tree().create_timer(0.5).timeout


func _step(m: Node, s: String) -> void:
	match s:
		"main", "friends", "settings", "sound", "access", "keys":
			m.menu.show_page(s)
		"pause":
			await _yard(m)
			Game.world.hud.close()
			m.menu.open(true)
		"rich":                                               # somebody who has played for a while
			Game.profile.xp = {&"rick": 900, &"affy": 260}
			Game.profile.scrap = 245
			Game.profile.played = 9
			Game.profile.parts = [&"dot", &"brake"]
			Game.profile.gear = [&"gauze", &"press", &"stove", &"antenna", &"lures"]
			Game.profile.perks = {&"rick": {1: &"pockets", 2: &"planted", 3: &"stubborn", 4: &"topup", 5: &"eight", 6: &"doorman"}}
			Game.loadouts(&"rick")[0].sight = &"dot"
			Game.loadouts(&"rick")[0].barrel = &"brake"
			for map: StringName in Data.CAMPAIGNS[0].maps:
				Game.profile.done[map] = 1
			Game.profile.secrets = {"detour/0": "The night shift", "main_street/0": "Behind the screen", "main_street/eggs": "Out Of Order"}
			Game.profile.notes = {"clinic/0": ["Sign-in sheet", "NAME: Gary"], "detour/1": ["Motel bill", "..."]}
			Game.profile.tally = {"heads": 97, "specials": 41, "saves": 6, "clean": 1, "secrets": 2, "closed": 1}
			Game.profile.won = [&"specials", &"clean", &"closed"]
			Game.profile.hats = ["antlers"]
			Game.profile.told = {"doc": true}
		"tab":
			await _yard(m)
			m.menu.shut()
			Game.world.hud.close()
			Game.world.hud.draw.scores = true
		_:
			await _yard(m)
			var w := Game.world
			m.menu.shut()
			if s.begins_with("yard"):
				w.hud.close()
				var p: Array = {"yard": [w.level.start, w.player.yaw], "yard2": [Vector3(0, 0, 4), 0.6], "yard3": [Vector3(4, 0, 0), 2.4], "yard4": [Vector3(-6, 0, -4), -1.6], "yard5": [Vector3(0, 0, -8), 3.1], "yard6": [Vector3(-13.5, 0, 0.4), 1.5], "yard7": [Vector3(7.0, 0, 13.5), 3.9], "yard9": [Vector3(-4.2, 0, 9.5), 2.9], "yard8": [Vector3(5, 0, -6), -0.9]}[s]
				w.player.position = p[0]
				w.player.yaw = p[1]
				w.player.cam.yaw = p[1]
				w.player.reset_physics_interpolation()
			elif s == "paper":
				w.hud._panels.title = "Triage card"
				w.hud._panels.text = "Patient: male, 60s, mail carrier\nTemp: 104\n\nTell them to stop the trucks. It isn't just the bites."
				w.hud.open("paper")
			elif s == "results":
				w.hud._panels.result = {"won": true, "score": {1: {"kills": 62.0, "damage": 6200.0, "heads": 21.0, "taken": 88.0, "saves": 2.0, "shots": 210.0, "hits": 150.0}, -1: {"kills": 31.0, "damage": 4100.0, "heads": 6.0, "taken": 230.0, "friendly": 44.0}}, "share": 1.0, "secs": 612.0, "xp": 140, "names": {1: ["Rick", &"rick"], -1: ["Affy", &"affy"]}}
				w.hud._panels.extra = {"levels": 1, "won": [Growth.CHALLENGES[6]], "steps": true}
				w.hud.open("results")
			else:
				w.hud.open(s)
