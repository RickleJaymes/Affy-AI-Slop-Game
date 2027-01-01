## Somebody else's survivor, as they last told us.
class_name Friend
extends Node3D

var peer := 0
var world: World
var body := Body.new()
var id: StringName = &""
var state := 0
var health := 1.0
var seen := 1.0
var hidden := false
var look := Vector3.FORWARD
var help: Thing
var heard := false
var _to := Vector3.ZERO
var _vel := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.0
var _aim := 0.0
var _flags := 0
var _age := 0.0
var _swing := -1.0
var _kind := 0
var _len := 0.6
var _roll := -1.0
var _tag: Label3D
var _torch: SpotLight3D


func setup(w: World, p_peer: int, p_id: StringName) -> void:
	world = w
	peer = p_peer
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(body)
	dress(p_id)
	_tag = Label3D.new()
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.fixed_size = true
	_tag.pixel_size = 0.0011
	_tag.font_size = 26
	_tag.outline_size = 8
	_tag.position.y = 2.1
	add_child(_tag)
	help = Thing.make(self, Vector3.ZERO, "", "help", [peer], 2.6, 2.2)
	help.enabled = false
	_torch = SpotLight3D.new()
	_torch.spot_range = 20.0
	_torch.spot_angle = 30.0
	_torch.light_energy = 3.5
	_torch.light_color = Color(1.0, 0.93, 0.8)
	_torch.position = Vector3(0.2, 1.5, -0.4)
	add_child(_torch)
	visible = false


func is_low() -> bool:
	return _flags & 4 != 0


## One of the dead has hold of them.
func is_held() -> bool:
	return _flags & 64 != 0 and state == Player.UP


func dress(p_id: StringName) -> void:
	if id == p_id:
		return
	id = p_id
	if body.sk:
		body.mesh.mesh = People.survivor(id)
	else:
		body.setup(People.survivor(id))


func torch_on() -> bool:
	return _flags & 16 != 0


func take(s: Array) -> void:
	if not heard or position.distance_to(s[0]) > 7.0:
		position = s[0]
		rotation.y = s[1]
	heard = true
	visible = true
	_age = 0.0
	_to = s[0]
	_yaw = s[1]
	_pitch = s[2]
	_vel = s[3]
	_aim = s[4]
	body.hold(s[5])
	_flags = s[6]
	state = _flags & 3
	health = s[7]
	seen = s[8]
	hidden = _flags & 32 != 0
	look = Vector3(-sin(s[9]), 0, -cos(s[9]))
	dress(s[10])
	body.wear(Game.run.get("wear", {}).get(id, ""))


func act(what: String, more: Array) -> void:
	match what:
		"swing0", "swing1", "heavy", "shove", "quiet", "throw":
			_swing = 0.0
			_kind = {"swing0": 0, "swing1": 1, "heavy": 2, "shove": 3, "quiet": 4, "throw": 5}[what]
			_len = {"heavy": 0.9, "quiet": 1.3}.get(what, 0.55)
			Sound.at("melee_swing", position + Vector3(0, 1.3, 0), -8.0, 4.0)
		"roll":
			_roll = 0.0
			body.roll_way = Basis(Vector3.UP, _yaw).inverse() * (more[0] as Vector3)
		"heal":
			Sound.at("use_bandage", position + Vector3(0, 1.2, 0), -6.0, 3.0)


func _process(delta: float) -> void:
	if not heard:
		return
	_age += delta
	var ahead := _to + _vel * minf(_age, 0.2)
	position = position.lerp(ahead, 1.0 - exp(-14.0 * delta))
	rotation.y = lerp_angle(rotation.y, _yaw, 1.0 - exp(-14.0 * delta))
	body.velocity = basis.inverse() * (_vel * Vector3(1, 0, 1)) if _age < 1.0 else Vector3.ZERO
	body.pitch = _pitch
	body.aim = Body._damp(body.aim, _aim, 12.0, delta)
	body.crouch = Body._damp(body.crouch, 1.0 if _flags & 4 else 0.0, 11.0, delta)
	body.grounded = _flags & 8 != 0
	body.down = Body._damp(body.down, 1.0 if state == Player.DOWN else 0.0, 7.0, delta)
	body.fall = Body._damp(body.fall, 1.0 if state == Player.DEAD else 0.0, 6.0, delta)
	_swing = _swing + delta * (Body.pace(_kind, _swing) if _kind < 3 else 1.0 / _len) if _swing >= 0.0 and _swing < 1.0 else -1.0
	_roll = _roll + delta / 0.48 if _roll >= 0.0 and _roll < 1.0 else -1.0
	body.swing = _swing
	body.swing_kind = _kind
	body.roll = _roll
	body.stagger = Body._damp(body.stagger, 0.5 if is_held() else 0.0, 12.0, delta)
	body.animate(delta)
	_torch.visible = _flags & 16 != 0
	_torch.rotation.x = _pitch
	help.enabled = state == Player.DOWN
	help.prompt = "Get %s up" % Net.name_of(peer)
	var d := position.distance_to(world.eye())
	_tag.visible = d > 3.0
	_tag.modulate = Net.color_of(peer) if state == Player.UP and not is_held() else Color(1.0, 0.25, 0.2)
	_tag.text = Net.name_of(peer) + ("\nGRABBED" if is_held() else "" if state == Player.UP else "\nDOWN" if state == Player.DOWN else "\nDEAD") + ("" if health > 0.35 or state != Player.UP else "\nhurt")
