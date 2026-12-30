## Strips of a body in motion: -- <out.png> <who> <mode,mode,...>
extends Node3D

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.5, 0.56, 0.62)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.66, 0.78)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, -2.4, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	add_child(sun)
	var fl := MeshInstance3D.new()
	var s := Shape.new()
	s.box(Vector3(0, -0.05, 0), Vector3(80, 0.1, 80), Color(0.36, 0.36, 0.37))
	fl.mesh = s.commit()
	add_child(fl)
	var modes := a[2].split(",")
	var n := 7
	for r in modes.size():
		for i in n:
			var b := Body.new()
			add_child(b)
			var is_dead := a[1] in ["dummy", "warm", "pretender"]
			b.setup(People.dead(a[1], i) if is_dead else People.survivor(a[1]), is_dead, (i * 0.37 + 0.1) if is_dead and modes[r] != "walk" else 0.3)
			b.position = Vector3(-i * 1.25, 0, r * -2.6)
			b.rotation.y = PI / 2 if modes[r] in ["walk", "jog", "sprint", "crouch"] else 0.45
			if not is_dead:
				b.hold("revolver" if modes[r] == "aim" else "machete")
			var t := float(i) / n
			match modes[r]:
				"walk": b.velocity = Vector3(0, 0, -1.4)
				"jog": b.velocity = Vector3(0, 0, -4.4)
				"sprint": b.velocity = Vector3(0, 0, -6.3)
				"crouch":
					b.velocity = Vector3(0, 0, -1.8)
					b.crouch = 1.0
				"strafe": b.velocity = Vector3(3.8, 0, 0)
				"aim":
					b.aim = 1.0
					b.pitch = -0.5 + t
				"swing": b.swing = t
				"heavy":
					b.swing = t
					b.swing_kind = 2
				"shove":
					b.swing = t
					b.swing_kind = 3
				"roll": b.roll = t
				"reach":
					b.reach = 1.0
					b.velocity = Vector3(0, 0, -1.4)
				"lunge": b.lunge = 1.0
				"fall": b.fall = t
				"down": b.down = 1.0
				"sit": b.sit = 1.0
			b.animate(0.0)
			b.sk.rotation.y = 0
			var speed := b.velocity.length()
			if speed > 0.1:
				b._phase = t * TAU
				b.animate(0.0001)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 30
	cam.position = Vector3(-3.7, 2.4 + modes.size() * 0.6, -9.5 - modes.size() * 2.6)
	cam.look_at(Vector3(-3.7, 0.7, -(modes.size() - 1) * 1.3))
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
