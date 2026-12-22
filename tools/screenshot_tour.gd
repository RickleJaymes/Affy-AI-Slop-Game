## Captures screenshots of the running game in the town for visual review.
## Run (needs a display): godot --path . -- --screenshots=<dir>[:name,name...]
extends Node

## name -> [hour, player position, camera yaw (deg), pitch (deg), what to do]
const SHOTS := {
	"start": [9.0, Vector3(3.6, 0.1, 12.5), 20.0, -6.0, []],
	"aim": [10.0, Vector3(-12, 0, 2.6), 75.0, -2.0, ["aim", "zombies:6:9"]],
	"back": [10.0, Vector3(-5, 0, 3), 200.0, -4.0, ["face:20"]],
	"pistol": [15.0, Vector3(20, 0, -50), -80.0, -3.0, ["slot:1", "aim", "zombies:4:7"]],
	"melee": [17.5, Vector3(-30, 0, 4), 60.0, -8.0, ["slot:2", "swing", "zombies:2:2.2"]],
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
	"inventory": [13.0, Vector3(-9, 0, 47), 170.0, -10.0, ["loot", "inventory"]],
	"container": [13.0, Vector3(-28.6, 0.05, -13.4), 62.0, -12.0, ["loot", "open"]],
	"map": [13.0, Vector3(3, 0, 12), 0.0, -8.0, ["map"]],
	"pause": [18.5, Vector3(3, 0, 12), 0.0, -8.0, ["pause"]],
	"settings": [18.5, Vector3(3, 0, 12), 0.0, -8.0, ["settings"]],
	"hurt": [18.0, Vector3(3, 0, 12), 0.0, -8.0, ["zombies:5:3", "hurt"]],
	"classes": [9.0, Vector3(3, 0, 12), 0.0, -8.0, ["classes"]],
	"perks": [18.5, Vector3(3, 0, 12), 0.0, -8.0, ["class:mechanic", "perks"]],
	"sentry": [18.8, Vector3(4, 0, -6), 0.0, -7.0, ["class:mechanic", "skill:0", "zombies:10:7", "wait:16"]],
	"frag": [10.0, Vector3(-12, 0, 2.6), 75.0, -5.0, ["class:gunner", "zombies:9:8", "boom:9"]],
	"slam": [17.0, Vector3(-30, 0, 4), 60.0, -12.0, ["class:bruiser", "zombies:5:2.4", "skill:0", "wait:3"]],
	"vanish": [15.0, Vector3(20, 0, -50), -80.0, -6.0, ["class:drifter", "skill:0", "zombies:4:6", "wait:4"]],
	"portrait_gunner": [17.0, Vector3(3.6, 0.1, 12.5), 200.0, -2.0, ["class:gunner", "portrait:0"]],
	"portrait_bruiser": [18.6, Vector3(-30, 0, 4), 60.0, -2.0, ["class:bruiser", "portrait:0"]],
	"portrait_mechanic": [15.5, Vector3(-9, 0, 47), 170.0, -2.0, ["class:mechanic", "base", "portrait:0"]],
	"portrait_drifter": [9.5, Vector3(-92, 0, -46), 10.0, 0.0, ["class:drifter", "portrait:0"]],
	"death": [18.0, Vector3(3, 0, 12), 0.0, -8.0, ["zombies:5:3", "die"]],
}

var argument := ""

var _player: Player
var _game: Node
var _extra: Array = []      # camera and light of a portrait


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	_game = get_parent()
	_player.input_override = true
	var dir := argument.get_slice(":", 0)
	var wanted: PackedStringArray = argument.get_slice(":", 1).split(",") if ":" in argument else PackedStringArray(SHOTS.keys())
	await _frames(4)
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
		print("%s: %d draws, %d triangles" % [id, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		_reset()
	App.quit(get_tree())


func _do(what: String) -> void:
	var parts := what.split(":")
	var screen := _game.get_node("InventoryScreen") as InventoryScreen
	match parts[0]:
		"class":
			for c in ClassData.all():
				if c.id == parts[1]:
					_player.role.choose(c)
			await _frames(12)
		"classes":
			_game.get_node("ClassSelect").open(_player)
			await _frames(12)
		"perks":
			_player.role.add_xp(280)
			_player.role.take_perk(_player.role.data.perks[0])
			_game.get_node("SkillScreen").open()
		"skill":
			_player.role.use(int(parts[1]))
		"wait":
			await _frames(int(parts[1]))
		"boom":
			Blast.explode(_player, _player.global_position + Basis(Vector3.UP, _player.camera_rig.yaw) * Vector3(0, 0, -float(parts[1])), 6.5, 170.0)
			await _frames(2)
		"portrait":
			await _portrait(parts[1] == "1")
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
		"swing":
			Input.action_press("fire")
			await _frames(4)
		"fire":
			_player.weapons._fire()
			_player.weapons._flash._timer = 5.0
		"light":
			_player.flashlight.set_on(true)
		"zombies":
			await _spawn(int(parts[1]), float(parts[2]))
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
		"loot":
			_give_loot()
		"inventory":
			screen.open()
			_player.crafter.enqueue(Items.recipes[0], 2)
		"open":
			await _frames(6)
			if _player.interactor.focused:
				_player.interactor.focused.interacted.emit(_player)
		"map":
			var map := _game.get_node_or_null("HUD/BigMap")
			if map:
				map.toggle()
		"pause":
			_game.get_node("PauseMenu").set_paused(true)
		"settings":
			_game.get_node("PauseMenu").set_paused(true)
			_game.get_node("PauseMenu")._show_settings(true)
		"hurt", "die":
			_player.health.invulnerable = false
			_player.health.take_damage(DamageInfo.create(78 if parts[0] == "hurt" else 500, DamageInfo.Type.ZOMBIE, _player.global_position, Vector3(1, 0, 0.3), null))
			await _frames(3 if parts[0] == "hurt" else 45)


## Puts a camera in front of the character, with the HUD off.
func _portrait(light: bool) -> void:
	_game.get_node("HUD").visible = false
	var yaw := _player.camera_rig.yaw
	var cam := Camera3D.new()
	cam.fov = 21.0
	_game.add_child(cam)
	var turn := Basis(Vector3.UP, yaw)
	cam.look_at_from_position(_player.global_position + turn * Vector3(-0.75, 1.5, -2.7), _player.global_position + turn * Vector3(0.0, 1.5, 0))
	cam.make_current()
	var fill := OmniLight3D.new()
	fill.light_energy = 6.0 if light else 1.3
	fill.light_color = Color(1.0, 0.86, 0.7) if not light else Color(0.65, 0.8, 1.0)
	fill.omni_range = 6.0
	fill.position = _player.global_position + turn * Vector3(-1.9, 2.1, -1.7)
	_game.add_child(fill)
	_extra = [cam, fill]
	for i in 14:
		_player.model.rotation.y = yaw + 0.25
		await _frames(1)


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
	for n: Node in _extra:
		n.queue_free()
	_extra.clear()
	_game.get_node("HUD").visible = true
	_player.camera_rig.camera.make_current()
	for a in ["aim", "fire"]:
		Input.action_release(a)
	_game.get_node("Zombies").despawn_all()
	_player.flashlight.set_on(false)
	if _player.weapons._flash:
		_player.weapons._flash._timer = 0.0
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
