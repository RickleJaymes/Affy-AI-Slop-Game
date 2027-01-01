## Pictures of a map. xvfb-run godot --path . res://tools/shots.tscn -- <folder/prefix> map=detour seed=3 at="name:x,y,z,yaw,pitch;..." zeds=1 hud=0
## Without `at` the level's own list of spots.
extends Node

var opt := {"map": "detour", "seed": "3", "hard": "1", "at": "", "hud": "0", "zeds": "1", "fov": "75", "size": "1", "stage": "0"}


func _enter_tree() -> void:
	Game.testing = true


func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0]
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	Game.character = &"rick"
	Game.run = {"hard": int(opt.hard), "friendly": false, "bots": []}
	var w := World.new()
	add_child(w)
	Game.world = w
	w.build({"map": StringName(opt.map), "seed": int(opt.seed), "hard": int(opt.hard), "serial": 1})
	w.hud.visible = opt.hud == "1"
	var cam := Camera3D.new()
	cam.fov = float(opt.fov)
	cam.far = 900.0
	add_child(cam)
	for i in 4:
		await get_tree().process_frame
	w.player.god = true
	for n in int(opt.stage):
		w.level.on_tell("stage", [n + 1, 1])
	for s: String in String(opt.at).split(";", false):
		var v := s.get_slice(":", 1).split_floats(",")
		var at := Vector3(v[0], v[1], v[2])
		cam.position = at
		cam.rotation = Vector3(v[4] if v.size() > 4 else 0.0, v[3], 0)
		cam.reset_physics_interpolation()
		cam.make_current()
		for m in w.find_children("*", "GPUParticles3D", true, false):
			(m as GPUParticles3D).speed_scale = 1.0
		await get_tree().create_timer(1.2).timeout
		get_viewport().get_texture().get_image().save_png("%s%s.png" % [out, s.get_slice(":", 0)])
	get_tree().quit()
