## What happens in The Rows, on top of what happens anywhere (local.gd). What there is stands in places.gd.
## Kept in World.st besides: mow (0 not yet, 1 running, 2 through the wall) and lies.
class_name Rows
extends Local

const HOLD_CRANK := 9.0

var places: Places
var mow_t := -99.0                      ## seconds into the harvest; below zero it's only starting up
var _engine: AudioStreamPlayer3D
var _shift_noise := 0.0
var _crank := [-99.0, -99.0]            ## host: when each was last turned
var _crank_show := [0.0, 0.0]
var _tick := 0.0
var _hog := 3.0
var _hogs_quiet := false
var _rustle := {}
var _look := 0.0


static func more() -> Dictionary:
	return {"mow": 0, "lies": {}}


func _ready_up() -> void:
	places = site
	_engine = AudioStreamPlayer3D.new()
	var s := (Sound.stream("harvester_run") as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	_engine.stream = s
	_engine.unit_size = 9.0
	_engine.max_distance = 130.0
	_engine.bus = Sound.EFFECTS
	places.harvester.add_child(_engine)


func catch_up() -> void:
	super()
	if int(Game.run.clears[0]) > 0:
		places.cellar.mesh = Props.get_mesh("cellar", 1)
	for i in places.lie_things.size():
		if st.lies.has(i):
			_lie_gone(i)
	if "corn_knife" in Game.run.gear:
		_knife_gone()
	for name: String in st.found:
		if name == "night":
			world.maze.open_extra("night", true, true)
		elif name == "silo":
			_silo_open(true)
	if st.night:
		world.maze.open_extra("night", true, true)
		mood.night = 1.0
	if int(st.mow) == 2:
		world.maze.open_extra("mow", true, true)
		places.start_harvest()
		places.end_harvest()
		_hole()
	elif int(st.mow) == 1 and mow_t < -50.0:
		_start_mow()
	_home(false)


func ask(peer: int, what: String, a: Array) -> void:
	match what:
		"lie":
			var i: int = a[0]
			if st.lies.has(i) or i < 0 or i >= plan.lies.size():
				return
			var low: bool = a[1]
			Net.tell("lie", [i, low, peer])
			_learn("polite-%d" % i)
			if low:
				Net.tell_to(peer, "got", [{"scrap": 12}])
				return
			world.count("fooled")
			var at := plan.lies[i].at as Vector3
			await get_tree().create_timer(2.2).timeout
			if is_inside_tree() and not world.over:
				Net.tell("scream", [at + Vector3(_rng.randf_range(-22, 22), 0, _rng.randf_range(-22, 22))])
				world.horde.rally(at, 32.0)
				for k in 2:
					var d := world.horde.spawn_somewhere(17.0, 0)
					if d:
						world.horde._listen(d, at, 30.0)
		"crank":
			_turn_crank(int(a[0]))
		"cellar":
			_way_on(peer, places.cellar.position, "Barred from below. It'll open for whoever brings this hour home.", "storm cellar")
		"knife":
			_find_gear(peer, "corn_knife")
		_:
			super(peer, what, a)


func _turn_crank(i: int) -> void:
	if st.found.has("silo") or i < 0 or i > 1:
		return
	_crank[i] = st.clock
	world.horde.noise(places.crank_things[i].position, 11.0)
	if st.clock - _crank[1 - i] < HOLD_CRANK:
		Net.tell("found", ["silo"])
	else:
		Net.tell("crank", [i])


func ready_to_slip() -> bool:
	return int(st.mow) != 1 and super()

# --- Told to everybody --------------------------------------------------------------------------------------------------------------------------------------------

func told(what: String, a: Array) -> void:
	match what:
		"mow":
			st.mow = 1
			_start_mow()
		"mown":
			st.mow = 2
			world.maze.open_extra("mow", true, true)
			places.end_harvest()
			mow_t = -99.0
			_engine.stop()
			_hole()
			var at := places.harvester.position
			Sound.at("structure_break", at, 6.0, 16.0, 0.6)
			Sound.at("explosion", at, 0.0, 16.0, 0.7)
			Fx.burst(world, at + Vector3(0, 2.5, -2.5), Color(0.5, 0.48, 0.44), 40, 7.0, 0.3, 1.4)
			Fx.dust(world, world.maze._edge_xf(plan.extra.mow))
			world.player.cam.shake(clampf(26.0 / maxf(at.distance_to(world.player.position), 1.0), 0.0, 1.4))
			world.hint("The combine went through the north wall of the field")
			say("harvested")
		"found":
			st.found[a[0]] = true
			if a[0] == "silo":
				_silo_open(false)
				say("silo")
			else:
				say("night")
		"crank":
			_crank_show[a[0]] = HOLD_CRANK
			Sound.at("ratchet", places.cranks[a[0]].global_position, 0.0, 6.0)
			world.hint("It slowly turns back. The other one, quick.")
		"lie":
			st.lies[a[0]] = true
			_lie_gone(a[0])
			if a[1]:
				Sound.at("cloth_rip", plan.lies[a[0]].at, -6.0, 3.0)
				say("rubbed", 5.0)
			else:
				if a[2] == Net.my_id():
					world.hud.talk([["scrappy", Lore.PAGES["polite-%d" % a[0]][1]]], true)
				say("fooled", 5.0)
		"gear":
			_knife_gone()
			world.player.refit()
			world.hud.big("Corn knife", "Dell's. Everybody gets one like it from now on.", 5.0)
			Sound.ui("reward", -4.0)
		"dark":
			super(what, a)
			Sound.at("lamp_out", places.barn_lights[0].global_position, 0.0, 8.0)
			Sound.at("lamp_out", places.clock_at, 0.0, 6.0)
		_:
			super(what, a)


func on_solved(i: int) -> void:
	if Net.guest or plan.riddles[i].kind != "scarecrows" or int(st.mow) > 0:
		return
	await get_tree().create_timer(3.4).timeout
	if is_inside_tree() and not world.over and int(st.mow) == 0:
		Net.tell("mow", [])


func _slip(on: bool) -> void:
	super(on)
	if on:
		world.maze.open_extra("night", true)
		Sound.ui("vanish", -8.0, 0.5)
		if not st.hour:
			world.hud.big("4:00 PM", "Stay low. They count who's standing.", 4.0)
			say("slip", 30.0)
	else:
		if not st.found.has("night"):
			world.maze.open_extra("night", false)
		say("dawn", 30.0)

func _start_mow() -> void:
	mow_t = -4.2
	places.start_harvest()
	Sound.at("harvester_start", places.harvester.position + Vector3(0, 2, 0), 8.0, 22.0, 1.0, 0.0)
	world.hint("Something in the corn has started up. The clearing is safe.")
	say("harvest")

# --- How things look --------------------------------------------------------------------------------------------------------------------------------------------------

func _lie_gone(i: int) -> void:
	places.lie_things[i].enabled = false
	(places.lie_things[i].get_child(0) as MeshInstance3D).set_instance_shader_parameter("tint", Color(0.5, 0.5, 0.5))


func _knife_gone() -> void:
	places.knife_thing.visible = false
	places.knife_thing.enabled = false


func _silo_open(at_once: bool) -> void:
	world.maze.open_extra("silo", true, true)
	for t in places.crank_things:
		t.enabled = false
	if at_once:
		places.silo_door.visible = false
		return
	Sound.at("gate_open", places.silo_door.position, 4.0, 10.0)
	var t := create_tween()
	t.tween_property(places.silo_door, "position:y", -12.6, 4.0).set_trans(Tween.TRANS_SINE)
	t.tween_callback(places.silo_door.hide)


## What's left of the wall, along both sides of the hole.
func _hole() -> void:
	var xf := world.maze._edge_xf(plan.extra.mow)
	for p: Vector2 in [Vector2(-2.2, 0.8), Vector2(2.3, -0.4), Vector2(2.2, 1.0), Vector2(-2.3, -1.0)]:
		Build.prop(self, "rubble", 0, xf * Vector3(p.x, 0, p.y), p.x * 3.0, 1.0, false)


## The house, a little different every time somebody has been away from it.
func _home(speak: bool) -> void:
	var n := int(st.home)
	var o := plan.origin("house")
	places.table.mesh = Props.get_mesh("supper", mini(n, 5))
	places.guest.visible = n in [2, 3]
	if n == 2:
		places.guest.position = o + Vector3(8.6, 0, 16.9)
		places.guest.rotation.y = -0.6
	elif n == 3:
		places.guest.position = o + Vector3(9.7, 0, 14.4)
		places.guest.rotation.y = -0.75
	places.fifth.visible = n == 4
	if speak:
		_been_home = false

# --- Every frame --------------------------------------------------------------------------------------------------------------------------------------------------------

func _own(delta: float) -> void:
	if _mowing():
		_mow(delta)


func _mowing() -> bool:
	return mow_t > -50.0


## The harvester goes its way, the same for everybody. Each computer minds its own player, the host minds the dead.
func _mow(delta: float) -> void:
	var before := mow_t
	mow_t += delta
	var h := places.harvester
	if mow_t < 0.0:
		h.rotation.z = sin(mow_t * 60.0) * 0.006
		return
	if before < 0.0:
		_engine.play()
	var t := minf(mow_t, places.mow_time())
	places.put_harvester(t, 1.0 - exp(-5.0 * delta))
	places.cut_until(t)
	places.reel.rotation.x -= delta * 7.0
	h.rotation.z = sin(mow_t * 41.0) * 0.006
	var inv := h.global_transform.affine_inverse()
	var p := world.player
	var l := inv * p.position
	if absf(l.x) < 2.35 and l.z > -4.1 and l.z < 2.8 and p.position.y < 2.0:
		var side := h.global_basis.x * (1.0 if l.x >= 0 else -1.0)
		if l.z < -1.2:
			p.hurt(58.0, h.position)
			p.cam.shake(1.0)
		p.velocity = side * 9.0 + Vector3(0, 1.5, 0)
	if Engine.get_process_frames() % 3 == 0:
		Fx.burst(world, h.global_transform * Vector3(_rng.randf_range(-2, 2), 1.0, -3.4), Color(0.72, 0.62, 0.3), 5, 4.0, 0.12, 0.8)
	if Net.guest:
		return
	for d: Dead in world.horde.all.values():
		var q := inv * d.position
		if d.is_up() and absf(q.x) < 2.3 and q.z > -4.0 and q.z < 1.0:
			world.horde.hurt(d.id, 9999.0, -h.global_basis.z, "shot", 0)
	_shift_noise -= delta
	if _shift_noise <= 0.0:
		_shift_noise = 1.5
		world.horde.noise(h.position, 30.0)
	if mow_t >= places.mow_time():
		Net.tell("mown", [])


func _show(delta: float) -> void:
	var me := world.player
	var here := me.position
	var headless := DisplayServer.get_name() == "headless"
	_swing(delta)
	for i in 2:
		_crank_show[i] = maxf(_crank_show[i] - delta, 0.0)
		places.cranks[i].rotation.x = -_crank_show[i] * 0.9
	for i in places.lie_things.size():
		var t := places.lie_things[i]
		if t.enabled:
			t.prompt = "Rub it out" if me.is_low() else "Read Scrappy's mark"
			t.hold = 0.9 if me.is_low() else 0.0
			t.args[1] = me.is_low()
	# The clock, the hogs: both know before anybody else does.
	var still := mood.hush > 0.0 or bool(st.night)
	_tick -= delta
	if _tick <= 0.0 and not still:
		_tick = 1.0
		if here.distance_to(places.clock_at) < 16.0:
			Sound.at("tick", places.clock_at, -9.0, 3.0, 1.0, 0.01)
	_hog -= delta
	if _hog <= 0.0:
		_hog = _rng.randf_range(1.6, 4.5)
		var pen := places.hogs[0].global_position
		if here.distance_to(pen) < 34.0:
			var up := still
			for d: Dead in world.horde.all.values():
				up = up or d.is_up() and d.state not in [Dead.SLEEP, Dead.FEED] and d.position.distance_to(pen) < 15.0
			if up and not _hogs_quiet and here.distance_to(pen) < 14.0:
				say("hush", 150.0)
			_hogs_quiet = up
			if not up:
				Sound.at("hog_%d" % (_rng.randi() % 3 + 1), places.hogs.pick_random().global_position, -4.0, 5.0)
	# Lamps: they flicker in a power cut and before the hour slips.
	_dark = maxf(_dark - delta, 0.0)
	var lamp := 1.0
	if _dark > 0.0:
		lamp = 0.0 if fmod(_dark, 4.0) > 0.4 else 0.5
	elif mood.hush > 0.0:
		lamp = 0.15 if sin(mood.hush * 31.0) * sin(mood.hush * 12.0) > 0.1 else 1.0
	for l in places.barn_lights:
		l.light_energy = 3.0 * lamp
	places.home_light.light_energy = 2.6 * maxf(lamp, 0.35)             # never quite dark in there
	places.mill_lamp.light_energy = 1.8 + 1.4 * mood.night
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		_remark()
	if watcher and not headless:
		watcher.animate(delta)
	if headless:
		return
	# Who leans on the corn, and what is heard of it.
	var list: Array[Vector4] = []
	for p: Dictionary in world.people():
		if p.at.distance_to(here) < 45.0:
			list.append(Vector4(p.at.x, 1.0, p.at.z, 0.25))
	for d: Dead in world.horde.all.values():
		if list.size() >= 12:
			break
		var far := d.position.distance_to(here)
		if d.is_up() and far < 45.0 and plan.corn.has(plan.tile(d.position)):
			var moves := d.state in [Dead.WANDER, Dead.LOOK, Dead.CHASE, Dead.RISE, Dead.WINDUP]
			list.append(Vector4(d.position.x, 1.35 if moves else 0.8, d.position.z, 1.0 if moves else 0.0))
			if moves and far < 24.0:
				_rustle[d.id] = _rustle.get(d.id, 0.0) - delta
				if _rustle[d.id] <= 0.0:
					_rustle[d.id] = _rng.randf_range(0.7, 1.2)
					Sound.at("corn_rustle", d.position + Vector3(0, 1, 0), -4.0, 5.5)
	if plan.corn.has(plan.tile(here)) and Vector2(me.velocity.x, me.velocity.z).length() > 0.8:
		_rustle[-1] = _rustle.get(-1, 0.0) - delta
		if _rustle[-1] <= 0.0:
			_rustle[-1] = 0.55
			Sound.at("corn_rustle", here + Vector3(0, 1, 0), -16.0 if me.is_low() else -9.0, 3.0, 1.15)
	while list.size() < 12:
		list.append(Vector4.ZERO)
	places.corn_look.set_shader_parameter("movers", list)


## What anybody would say on seeing it for the first time.
func _remark() -> void:
	var me := world.player
	if not me.is_up():
		return
	if plan.safe.has(plan.tile(me.position)):
		say("home%d" % int(st.home) if int(st.home) > 0 else "house")
		return
	for d: Dead in world.horde.all.values():
		var far := d.position.distance_to(me.position)
		if far < 10.0 and d.state in [Dead.SLEEP, Dead.FEED] and me.look_way().dot((d.position - me.position).normalized()) > 0.7 and plan.sight(me.position, d.position):
			say("sleeper" if d.state == Dead.SLEEP else "feeding")

