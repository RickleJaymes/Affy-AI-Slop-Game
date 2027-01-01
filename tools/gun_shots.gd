## Pictures of a shot, frame by frame: what the gun, the camera and whoever gets hit do.
## godot --fixed-fps 30 --path . res://tools/gun_shots.tscn -- gun=pump out=/tmp/x_ frames=5 [aim=1] [at=x,y,z]
extends "res://tools/feature_test.gd"


func _ready() -> void:
	var o := {"gun": "pump", "out": "/tmp/shot_", "frames": "5", "aim": "0", "at": "0,0.1,-184"}
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	await open(&"rick", [], &"detour")
	w.director.on = false
	var at: PackedStringArray = String(o.at).split(",")
	await fresh(Vector3(float(at[0]), float(at[1]), float(at[2])))
	p.take(StringName(o.gun), 1)
	p.slot = 0 if StringName(o.gun) in Arsenal.PRIMARIES else 1
	p._dress()
	p.god = true
	for i in 3:
		var z := w.horde.spawn(Zed.COMMON, p.position + Vector3(-0.7 + i * 0.9, 0, -5.0 - i * 0.7), PI)
		z.state = Zed.CHASE
		if i == 0:
			b.at = z
	b.aim = o.aim == "1"
	w.horde.frozen = true
	p.brain = b
	for i in 9:
		await get_tree().process_frame
		p.cam.yaw = p.yaw
		p.cam.pitch = p.pitch
	w.horde.frozen = false
	for i in int(o.frames):
		b.fire = i < 1 or Arsenal.of(StringName(o.gun)).get("auto", false)
		var aimed := Arsenal.weight(StringName(o.gun))
		if i == 0:
			p.cam.punch(aimed)                      # a puppet's camera doesn't get any of it by itself
		p.cam.yaw = p.yaw
		p.cam.pitch = p.pitch
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s%s_%d.png" % [o.out, o.gun, i])
	get_tree().quit()
