## Poses side by side: -- <out.png> <back|side|front|close> <spec,spec...>   spec: gun[:low|ready|aim|run|down|hang|shove][:clip:u][:who]
extends Node3D

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.42, 0.48, 0.55)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.6, 0.66, 0.78)
	e.environment.ambient_light_energy = 0.7
	add_child(e)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 1.5
	add_child(sun)
	var sun2 := DirectionalLight3D.new()
	sun2.rotation = Vector3(-0.3, 3.6, 0)
	sun2.light_energy = 0.5
	add_child(sun2)
	var specs: Array = a[2].split(",")
	var cols := mini(specs.size(), 5)
	var turn: float = {"back": 0.4, "side": -PI / 2, "front": PI - 0.5, "close": PI + 0.5, "left": PI / 2}[a[1]]
	var i := 0
	for spec: String in specs:
		var w := spec.split(":")
		var n := Node3D.new()
		n.position = Vector3((i % cols - (cols - 1) * 0.5) * 1.6, -(i / cols) * 2.1, 0)
		n.rotation.y = turn
		add_child(n)
		var b := Body.new()
		n.add_child(b)
		b.setup(People.survivor(StringName(w[4]) if w.size() > 4 else &"rick"))
		b.arm(StringName(w[0]))
		var mode := w[1] if w.size() > 1 else "low"
		match mode:
			"ready": b.raised = 1.0
			"aim":
				b.raised = 1.0
				b.aim = 1.0
			"run": b.velocity = Vector3(0, 0, -6.3)
			"down":
				b.down = 1.0
				b.raised = 1.0
			"hang": b.hang = 1.0
			"shove":
				b.swing = 0.3
				b.swing_kind = 3
			"up":
				b.raised = 1.0
				b.pitch = 0.6
			"dip":
				b.raised = 1.0
				b.pitch = -0.6
		if w.size() > 3:
			b.clip = StringName(w[2])
			b.clip_u = float(w[3])
		for k in 24:
			b.animate(0.016)
		i += 1
	var cam := Camera3D.new()
	cam.fov = 24
	add_child(cam)
	var rows := ceilf(float(specs.size()) / cols)
	var view := get_viewport().get_visible_rect().size
	var need := maxf(rows * 2.15, cols * 1.65 * view.y / view.x) * 0.5 / tan(deg_to_rad(12))
	cam.position = Vector3(0, 1.0 - (rows - 1) * 1.05 + need * 0.06, need)
	cam.look_at(Vector3(0, 1.0 - (rows - 1) * 1.05, 0))
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
