## A car whose alarm still works. Kick it, and everything with ears has something better to do.
class_name CarAlarm
extends Node3D

const ALARM := preload("res://assets/audio/generated/car_alarm.wav")
const KICK := preload("res://assets/audio/generated/structure_hit_metal.wav")
const SECONDS := 15.0
const BATTERY := 100.0               ## seconds until it can do it again
const REACH := 38.0

var ringing := 0.0
var spot: Interactable

var _rest := 0.0
var _beat := 0.0
var _blink: MeshInstance3D
var _manager: ZombieManager


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	spot = Interactable.create(Vector3(0.9, 0.7, 0.9), Vector3.UP * 0.8, "Kick the car")
	spot.around_solid = true
	spot.interacted.connect(func(_p: Player) -> void: start())
	add_child(spot)
	var k := MeshKit.new()
	for x: float in [-0.62, 0.62]:
		k.block(Vector3(0.16, 0.08, 0.03), MeshKit.place(Vector3(x, 0.62, -0.12)), Color(0.9, 0.42, 0.05), 0.0, 0.5, 0.004)
	_blink = k.instance(self, Vector3.ZERO, 60.0)
	_blink.material_override = _light()
	_blink.visible = false


static func _light() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.25, 0.03)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.42, 0.06)
	m.emission_energy_multiplier = 1.4
	return m


func start() -> void:
	if ringing > 0.0:
		return
	AudioManager.play_3d(KICK, global_position, -4.0, 0.05, 5.0, 40.0)
	if _rest > 0.0:
		Events.notice.emit("The battery needs a moment", Events.NOTICE_WARN)
		return
	ringing = SECONDS
	_beat = 0.0
	Events.notice.emit("They'll all go for the car", Events.NOTICE_ITEM)


func _physics_process(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	if ringing <= 0.0:
		return
	ringing -= delta
	_beat -= delta
	_blink.visible = fmod(ringing, 0.7) > 0.35
	if _beat <= 0.0:
		_beat = 1.4
		AudioManager.play_3d(ALARM, global_position + Vector3.UP, 2.0, 0.0, 16.0, 150.0)
		Events.noise_emitted.emit(global_position, 80.0, self)
		for z in _manager.alive_zombies():
			if not z.data.boss and z.global_position.distance_to(global_position) < REACH:
				z.lure(global_position, 2.4)
	if ringing <= 0.0:
		_rest = BATTERY
		_blink.visible = false
