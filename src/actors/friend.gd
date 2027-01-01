## Somebody else's survivor, as they last told us. Looks like a Player from outside.
class_name Friend
extends Node3D

var world: World
var me: Survivor
var body := Body.new()
var id: StringName = &""
var heard := false
var using := 0.0
var _to := Vector3.ZERO
var _vel := Vector3.ZERO
var _turn := 0.0
var _pitch := 0.0
var _bits := 0
var _aim := 0.0
var _raise := 0.0
var _clip := &""
var _clip_u := 0.0
var _clip_rate := 0.0
var _heard_u := 0.0
var _age := 0.0
var _swing := -1.0
var _kind := 0
var _shove := -1.0
var _roll := -1.0
var _torch: SpotLight3D


func setup(w: World, p: Survivor) -> void:
	world = w
	me = p
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(body)
	dress(p.who)
	_torch = SpotLight3D.new()
	_torch.spot_range = 20.0
	_torch.spot_angle = 28.0
	_torch.light_energy = 2.6
	_torch.light_color = Color(1.0, 0.94, 0.82)
	_torch.position = Vector3(0.2, 1.45, -0.4)
	add_child(_torch)
	visible = false


func dress(p_id: StringName) -> void:
	if id == p_id:
		return
	id = p_id
	if body.sk:
		body.mesh.mesh = People.survivor(id)
	else:
		body.setup(People.survivor(id))


func take(s: Array) -> void:
	if not heard or position.distance_to(s[1]) > 7.0:
		position = s[1]
		rotation.y = s[3]
	var was := _bits
	heard = true
	_to = s[1]
	_vel = s[2]
	_turn = s[3]
	_pitch = s[5]
	_bits = s[6]
	_aim = s[12]
	_raise = s[13]
	using = s[20]
	var g: StringName = s[9]
	if s.size() > 22 and s[22] is Array:
		body.fits = s[22].filter(func(f: Variant) -> bool: return f is StringName and Growth.PARTS.has(f)).slice(0, 3)
	if Arsenal.is_gun(g):
		if body.gun != g or body.fits != body._fits_on:
			body.hold("")
			body.arm(g)
	else:
		body.arm(&"")
		body.hold(String(g))
	body.sling(s[18])
	if s[10] != _clip or s[11] < _clip_u - 0.3:
		_clip = s[10]
		_clip_u = s[11]
		_clip_rate = 0.0
	elif _age > 0.01:
		_clip_rate = maxf((s[11] - _heard_u) / _age, 0.0)
		_clip_u = lerpf(_clip_u, s[11], 0.3)
	_heard_u = s[11]
	_age = 0.0
	if _bits & 64 and not was & 64:
		_shove = 0.0
	if _bits & 128 and not was & 128:
		_swing = 0.0
		_kind = 1 - _kind
	if _bits & 256 and not was & 256:
		_roll = 0.0
		body.roll_way = Basis(Vector3.UP, _turn).inverse() * (s[19] as Vector3)


func _process(delta: float) -> void:
	if not heard:
		return
	_age += delta
	visible = me.state != Survivor.WAITING
	position = position.lerp(_to + _vel * minf(_age, 0.2), 1.0 - exp(-14.0 * delta))
	rotation.y = lerp_angle(rotation.y, _turn, 1.0 - exp(-16.0 * delta))
	body.velocity = basis.inverse() * (_vel * Vector3(1, 0, 1)) if _age < 1.0 else Vector3.ZERO
	body.pitch = _pitch
	body.aim = Body._damp(body.aim, _aim, 12.0, delta)
	body.raised = Body._damp(body.raised, _raise, 12.0, delta)
	body.crouch = Body._damp(body.crouch, 1.0 if _bits & 8 or using > 0.05 else 0.0, 11.0, delta)
	body.grounded = _bits & 16 != 0 or me.state != Survivor.UP
	body.hang = Body._damp(body.hang, 1.0 if me.state == Survivor.HANG else 0.0, 12.0, delta)
	var pinned := me.held_by > 0 and world.horde.all.has(me.held_by) and (world.horde.all[me.held_by] as Zed).kind == Zed.PRETENDER
	body.down = Body._damp(body.down, 1.0 if me.state == Survivor.DOWN or me.held_by > 0 and not pinned else 0.0, 8.0, delta)
	body.fall = Body._damp(body.fall, 1.0 if me.state == Survivor.DEAD or pinned else 0.0, 7.0, delta)
	_clip_u += _clip_rate * delta
	body.clip = _clip if _clip_u < 1.0 else &""
	body.clip_u = clampf(_clip_u, 0.0, 1.0)
	_swing = _swing + delta * 1.8 if _swing >= 0.0 and _swing < 1.0 else -1.0
	_shove = _shove + delta / 0.45 if _shove >= 0.0 and _shove < 1.0 else -1.0
	_roll = _roll + delta / 0.46 if _roll >= 0.0 and _roll < 1.0 else -1.0
	body.swing = _shove if _shove >= 0.0 else _swing
	body.swing_kind = 3 if _shove >= 0.0 else _kind
	body.roll = _roll
	body.animate(delta)
	_torch.visible = _bits & 1024 != 0 and me.state != Survivor.DEAD and world.dark_enough()
	_torch.rotation.x = _pitch


func safe() -> bool:
	return _bits & 32 != 0


func shot() -> void:
	body.fire(Arsenal.weight(body.gun))
