## One of the dead, whoever runs it. The host decides what it does (horde.gd); this shows it and knows where it can be hit.
## They are used again and again: dress() makes one into the next one.
class_name Zed
extends Node3D

enum {COMMON, TOW, FRY, CART, DEACON, PLATES, PRETENDER, CARL, WATCHMAN}
enum {HEAD, TORSO, ARM, LEG, WEAK, ARMOR}
enum {IDLE, WANDER, ALERT, CHASE, ATTACK, STAGGER, FLOORED, LINK, BASH, DEAD, ACT, LURED}
const LOST_HEAD := 1
const LOST_ARM_L := 2
const LOST_ARM_R := 4
const LOST_LEG := 8

## hp, run, walk, size, radius; `name` is what the players get to read.
const KINDS := [
	{"name": "", "hp": 50.0, "run": 5.5, "walk": 0.9, "size": 1.0, "wide": 0.34},
	{"name": "Repo Man", "hp": 300.0, "run": 4.2, "walk": 1.4, "size": 1.08, "wide": 0.4, "text": "His hook drags you off. Shoot the cable or shove whoever he caught."},
	{"name": "Fry Cook", "hp": 480.0, "run": 2.3, "walk": 1.4, "size": 1.2, "wide": 0.5, "text": "Throws hot grease. Shoot the vat while it's over his head."},
	{"name": "Aisle Nine", "hp": 320.0, "run": 9.5, "walk": 1.8, "size": 1.02, "wide": 0.5, "text": "Runs you down with a cart. Step aside. It can't turn."},
	{"name": "Deacon", "hp": 260.0, "run": 2.4, "walk": 1.1, "size": 1.1, "wide": 0.38, "text": "Rings for the others. Kill him or shoot the bell."},
	{"name": "Steel Plate Steve", "hp": 520.0, "run": 2.5, "walk": 1.5, "size": 1.3, "wide": 0.62, "text": "Bullets bounce off his front. There's a gas tank on his back."},
	{"name": "Pretender", "hp": 220.0, "run": 6.6, "walk": 1.4, "size": 1.0, "wide": 0.34, "text": "Stands there like one of us. Goes for whoever is alone."},
	{"name": "Big Carl", "hp": 3600.0, "run": 5.3, "walk": 2.0, "size": 1.72, "wide": 0.85, "text": "His back is soft. He only shows it while he's after somebody."},
	{"name": "Night Watchman", "hp": 950.0, "run": 6.9, "walk": 1.3, "size": 1.16, "wide": 0.38, "text": "Stay out of his flashlight and leave him alone."},
]
const LOOKS := 20
const PIECES := [[People.HEAD, -1, 0.15, HEAD], [People.HIPS, People.HEAD, 0.235, TORSO], [People.ARM_L, People.FORE_L, 0.085, ARM], [People.FORE_L, People.HAND_L, 0.08, ARM], [People.ARM_R, People.FORE_R, 0.085, ARM], [People.FORE_R, People.HAND_R, 0.08, ARM],
		[People.THIGH_L, People.SHIN_L, 0.11, LEG], [People.SHIN_L, People.FOOT_L, 0.095, LEG], [People.THIGH_R, People.SHIN_R, 0.11, LEG], [People.SHIN_R, People.FOOT_R, 0.095, LEG]]

var id := 0
var kind := 0
var look := 0
var size := 1.0
var gone := 0                        ## what it has lost
var anim: AnimationPlayer
var sk: Skeleton3D
var mesh: MeshInstance3D
var clip := &""
var beat := 0                        ## counts up when a move starts again
var ablaze := false
var marked := 0.0                    ## seconds everybody sees it through walls
var gear: Node3D                     ## what a special carries, see Gear
var phase := 0                       ## what a special is up to, for its light and sound (specials.gd)
# Where it is to be drawn, from the host or from horde.gd itself:
var to := Vector3.ZERO
var to_yaw := 0.0
# Host only:
var state := IDLE
var since := 0.0
var hp := 50.0
var hp_full := 50.0
var at := Vector3.ZERO
var yaw := 0.0
var vel := Vector3.ZERO
var prey := 0
var way: Array = []                  ## [Vector3, link or null]
var step := 0
var next_way := 0.0
var next_think := 0.0
var next_hit := 0.0
var struck := false
var crawls := false
var hunts := false                   ## belongs to a horde: knows where everybody is
var asleep := false                  ## hasn't noticed anything yet
var rest := &"idle0"                 ## how it passes the time
var home := Vector3.ZERO
var stuck := 0.0
var mark := Vector3.ZERO
var side := 1.0                      ## which way round it comes
var link: Dictionary
var wall: Dictionary                 ## the barrier it is at
var hold := 0.0
var swift := 1.0
var burn := 0.0
var burn_by := 0
var quick := 0.0                     ## seconds the bell still drives it
var mem := {}                        ## what a special remembers
var unseen := 0.0                    ## seconds out of everybody's sight and reach
var last_by := 0
# Here only:
var dead_for := -1.0
var _was := &""
var _beat := 0
var _loop := true
var _last := Vector3.ZERO
var _pace := 0.0
var _jolt := Vector2.ZERO
var _tick := 0
var _slide := Vector3.ZERO
var _fall := 0.0
var _down_to := 0.0
var _joints := PackedVector3Array()
var _joints_at := -1
var _fire: Node3D
var _xray: ShaderMaterial


func _init() -> void:
	sk = People.skeleton()
	sk.name = "Sk"
	add_child(sk)
	mesh = MeshInstance3D.new()
	mesh.skin = People.skin()
	mesh.skeleton = NodePath("..")
	mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	sk.add_child(mesh)
	anim = AnimationPlayer.new()
	add_child(anim)
	anim.root_node = NodePath("..")
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	anim.add_animation_library(&"", ZedClips.library())
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func dress(m: Mesh) -> void:
	mesh.mesh = m


## Makes this one into somebody new.
func become(p_id: int, p_kind: int, p_look: int, p_at: Vector3, p_yaw: float) -> void:
	id = p_id
	kind = p_kind
	look = p_look
	gone = 0
	for b in 15:
		sk.set_bone_pose_scale(b, Vector3.ONE)
	size = KINDS[kind].size * (0.94 + 0.12 * fposmod(look * 0.377, 1.0) if kind == COMMON else 1.0)
	scale = Vector3.ONE * size
	dress(Gear.body_of(kind, look))
	if gear:
		gear.queue_free()
		gear = null
	gear = Gear.of(self)
	if gear:
		add_child(gear)
	ablaze = false
	if _fire:
		_fire.queue_free()
		_fire = null
	marked = 0.0
	mesh.material_overlay = null
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	dead_for = -1.0
	phase = 0
	at = p_at
	to = p_at
	_last = p_at
	position = p_at
	yaw = p_yaw
	to_yaw = p_yaw
	rotation = Vector3(0, p_yaw, 0)
	visible = true
	_was = &""
	_jolt = Vector2.ZERO
	_slide = Vector3.ZERO
	clip = &"idle0"
	beat = 0
	_beat = 0
	# the host's side
	state = IDLE
	since = 0.0
	hp = KINDS[kind].hp
	hp_full = hp
	vel = Vector3.ZERO
	prey = 0
	way = []
	step = 0
	next_way = 0.0
	next_think = 0.0
	next_hit = 0.0
	struck = false
	crawls = false
	hunts = false
	asleep = false
	home = p_at
	stuck = 0.0
	mark = p_at
	side = 1.0 if look % 2 == 0 else -1.0
	link = {}
	wall = {}
	hold = 0.0
	swift = 1.0
	burn = 0.0
	quick = 0.0
	mem = {}
	unseen = 0.0
	last_by = 0


## Host: a move, from its beginning.
func act(name: StringName) -> void:
	clip = name
	beat = (beat + 1) % 8


func play(name: StringName, blend := 0.12) -> void:
	_was = name
	_loop = ZedClips.CLIPS[name][1]
	anim.play(name, blend)
	anim.speed_scale = 1.0


func alive() -> bool:
	return dead_for < 0.0


func eyes() -> Vector3:
	return position + Vector3(0, 1.55 * size, 0)


func middle() -> Vector3:
	return joint(People.CHEST) if visible else position + Vector3(0, 1.1 * size, 0)


func joint(b: int) -> Vector3:
	var now := Engine.get_process_frames()
	if now != _joints_at or _joints.is_empty():
		_joints_at = now
		_joints.resize(15)
		var xf := global_transform
		for i in 15:
			_joints[i] = xf * sk.get_bone_global_pose(i).origin
	return _joints[b]


## Where a line first goes into it: [distance, part], or nothing.
func probe(from: Vector3, way_: Vector3, far: float, thick := 0.0) -> Array:
	var c := position + Vector3(0, 0.95 * size, 0)
	var along := clampf((c - from).dot(way_), 0.0, far)
	if (from + way_ * along).distance_squared_to(c) > 2.6 * size * size:
		return []
	var to_ := from + way_ * far
	var best := [INF, TORSO]
	if gear:
		best = Gear.probe(self, from, to_, best)
	for p: Array in PIECES:
		if p[3] == HEAD and gone & LOST_HEAD or p[3] == ARM and (gone & LOST_ARM_L and p[0] < People.ARM_R or gone & LOST_ARM_R and p[0] >= People.ARM_R):
			continue
		var a := joint(p[0])
		var b := joint(p[1]) if p[1] >= 0 else a
		var r: float = p[2] * size
		if p[3] == HEAD:                                      # the joint is at the neck
			var up := (a - joint(People.CHEST)).normalized()
			up = (up + global_basis * sk.get_bone_global_pose(People.HEAD).basis.y / size).normalized()
			a += up * 0.14 * size
			b = a + up * 0.05 * size
		var n := Geometry3D.get_closest_points_between_segments(from, to_, a, b)
		var d := n[0].distance_to(n[1])
		if d < r + thick:
			var t := from.distance_to(n[0]) - sqrt(maxf(r * r - d * d, 0.0))
			if t < best[0] - (0.12 if p[3] == HEAD else 0.0):        # near the neck it counts as the head
				best = [t, p[3]]
	return best if best[0] < INF else []


## Something has gone into it. Everywhere, at once; what it does to it is the host's to say.
func hit(part: int, place: Vector3, way_: Vector3, hard: float) -> void:
	var local := way_.rotated(Vector3.UP, -rotation.y)
	_jolt += Vector2(clampf(place.x - position.x, -1, 1) * (1.0 if local.z > 0 else -1.0), local.z) * 0.62 * clampf(hard, 0.5, 1.6)
	_jolt = _jolt.limit_length(1.25)
	if part == ARMOR:
		if Shots.now:
			Shots.now.sparks(place, -way_)
		_smack("ping_steel", place, -13.0)
		return
	if Shots.now:
		Shots.now.gore(place, way_, hard, part == HEAD)
	_smack("skull_%d" % (1 + randi() % 2) if part == HEAD else "flesh_%d" % (1 + randi() % 4), place, -5.0 if part == HEAD else -8.0)
	mesh.set_instance_shader_parameter("flash", 0.8)


static var _smacked := 0

## Every bullet is heard going in, but never two at the same instant.
static func _smack(what: String, at: Vector3, loud: float) -> void:
	var now := Time.get_ticks_msec()
	if now - _smacked >= 38:
		_smacked = now
		Sound.at(what, at, loud, 7.0, 1.0, 0.12)


## Off it comes.
func lose(what: int) -> void:
	if gone & what:
		return
	gone |= what
	var b: int = {LOST_HEAD: People.HEAD, LOST_ARM_L: People.FORE_L, LOST_ARM_R: People.FORE_R, LOST_LEG: People.SHIN_L if look % 2 == 0 else People.SHIN_R}[what]
	var p := joint(b)
	sk.set_bone_pose_scale(b, Vector3.ONE * 0.001)
	Fx.burst(get_parent(), p, Color(0.5, 0.03, 0.03), 26 if what == LOST_HEAD else 14, 5.0, 0.085, 0.8, Vector3.UP)
	if what == LOST_HEAD:
		Fx.burst(get_parent(), p, Color(0.8, 0.72, 0.6), 5, 4.5, 0.05, 0.8, Vector3.UP)


func die(way_: Vector3, hard: float, part: int) -> void:
	if not alive():
		return
	dead_for = 0.0
	state = DEAD
	mesh.material_overlay = null
	mesh.set_instance_shader_parameter("flash", 0.0)
	marked = 0.0
	var flat := Vector3(way_.x, 0, way_.z)
	flat = flat.normalized() if flat.length_squared() > 0.001 else Vector3(sin(rotation.y), 0, cos(rotation.y))
	var ahead := -Vector3(sin(rotation.y), 0, cos(rotation.y))
	var name := &"fall_b"
	if crawls or clip == &"crawl":
		name = &"crawl"
	elif hard >= 1.9:
		name = &"thrown"
		rotation.y = atan2(flat.x, flat.z)
	elif part == HEAD and hard < 1.2 and kind != CARL:
		name = &"crumple"
	elif flat.dot(ahead) > 0.3:
		name = &"fall_f"
	else:
		name = [&"fall_b", &"fall_s"][look % 2]
		if hard >= 1.0:
			rotation.y = atan2(flat.x, flat.z)
	var run := Vector3(vel.x, 0, vel.z)
	if Net.guest:
		run = (to - _last).limit_length(1.0) * 5.0
	_slide = flat * (1.1 + 3.2 * hard) + run * (0.5 if name != &"fall_f" else 0.8)
	_fall = 1.6 * hard if name == &"thrown" else 0.0
	clip = name
	if name == &"crawl":
		anim.pause()
	else:
		play(name, 0.07)
		anim.speed_scale = randf_range(0.95, 1.2)
	if gear:
		Gear.drop(self)
	if ablaze:
		blaze(true)


func blaze(on: bool) -> void:
	if on and _fire == null and DisplayServer.get_name() != "headless":
		_fire = Gear.flames(0.8)
		_fire.position.y = 0.9
		add_child(_fire)
	elif not on and _fire:
		_fire.queue_free()
		_fire = null
	ablaze = on


## Everybody sees it, whatever is in between.
func highlight(seconds: float) -> void:
	marked = maxf(marked, seconds)
	if mesh.material_overlay == null:
		mesh.material_overlay = Gear.xray(Color(1.0, 0.35, 0.2) if kind != COMMON else Color(0.95, 0.75, 0.4))


func frame(delta: float, eye: Vector3, seen: bool) -> void:
	_tick += 1
	var d := position.distance_to(eye)
	if marked > 0.0:
		marked -= delta
		if marked <= 0.0:
			mesh.material_overlay = null
	if not alive():
		_lie(delta, d)
		return
	var k := 1.0 - exp(-(19.0 if kind != CART else 30.0) * delta)
	position = position.lerp(to, k) if position.distance_squared_to(to) < 16.0 else to
	rotation.y = lerp_angle(rotation.y, to_yaw, 1.0 - exp(-13.0 * delta))
	if clip != _was or beat != _beat:
		var soft := 0.16
		if String(clip).begins_with("stag") or String(clip).begins_with("fall") or clip == &"thrown":
			soft = 0.05
		if clip == _was:
			anim.stop(true)
		play(clip, soft)
		_beat = beat
		if _loop:
			anim.seek(fposmod(id * 0.37, 1.0) * ZedClips.CLIPS[clip][0], false)
	var every := 1 if d < 16.0 and seen else 2 if d < 34.0 and seen else 4 if seen else 10
	if (_tick + id) % every != 0:
		return
	var dt := delta * every
	var v := (position - _last) / maxf(dt, 0.001)
	_last = position
	_pace = lerpf(_pace, Vector2(v.x, v.z).length() if v.length() < 14.0 else _pace, 0.4)
	if ZedClips.PACE.has(clip):
		anim.speed_scale = clampf(_pace / size / ZedClips.PACE[clip], 0.35, 1.9)
	anim.advance(dt)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if d < 26.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_jolt = _jolt.lerp(Vector2.ZERO, 1.0 - exp(-11.0 * dt))
	if _jolt.length_squared() > 0.0004:
		sk.set_bone_pose_rotation(People.CHEST, sk.get_bone_pose_rotation(People.CHEST) * Quaternion.from_euler(Vector3(_jolt.y, _jolt.x, 0)))
		sk.set_bone_pose_rotation(People.HEAD, sk.get_bone_pose_rotation(People.HEAD) * Quaternion.from_euler(Vector3(_jolt.y * 0.7, 0, _jolt.x * 0.5)))
		mesh.set_instance_shader_parameter("flash", clampf(_jolt.length() * 2.0, 0.0, 1.0))
	elif _tick % 30 < every:
		mesh.set_instance_shader_parameter("flash", 0.0)
	if gear and d < 70.0:
		Gear.frame(self, dt)


func _lie(delta: float, d: float) -> void:
	dead_for += delta
	if _slide.length_squared() > 0.01 or _fall != 0.0 or dead_for < 0.1:
		_slide *= exp(-4.5 * delta)
		var space := get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(position + Vector3(0, 0.5, 0), position + Vector3(0, 0.5, 0) + _slide * delta + _slide.normalized() * 0.3, Build.WALLS)
		if space.intersect_ray(q).is_empty():
			position += _slide * delta
		else:
			_slide = Vector3.ZERO
		q = PhysicsRayQueryParameters3D.create(position + Vector3(0, 0.6, 0), position - Vector3(0, 14, 0), Build.WALLS | Build.THINGS)
		var g := space.intersect_ray(q)
		_down_to = g.position.y if not g.is_empty() else position.y
		_fall -= 14.0 * delta
		position.y += _fall * delta
		if position.y <= _down_to:
			if _fall < -7.0:
				Sound.at("impact_flesh", position, -6.0, 5.0, 0.7)
			position.y = _down_to
			_fall = 0.0
	if dead_for < 1.4 and d < 60.0:
		anim.advance(delta)
	if dead_for > 9.0:
		position.y -= delta * 0.35
	if _fire and dead_for > 5.0:
		blaze(false)
