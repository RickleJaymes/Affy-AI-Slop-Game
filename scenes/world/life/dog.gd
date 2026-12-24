## Gravy, the dog nobody owns. Scratch his ears and he comes along: he growls at what he can smell
## before you can see it, and now and then he digs something up. Runs home when it gets too much.
class_name Dog
extends Critter

signal warned

enum Mood { HOME, FOLLOW, RUN_HOME }

const BARKS: Array[AudioStream] = [preload("res://assets/audio/generated/dog_bark_1.wav"), preload("res://assets/audio/generated/dog_bark_2.wav")]
const WHINE := preload("res://assets/audio/generated/dog_whine.wav")
const PANT := preload("res://assets/audio/generated/dog_pant.wav")
const HEEL := 2.6                    ## keeps this far from the player
const NOSE := 19.0                   ## smells zombies this far away
const BRAVE := 5                     ## more of them close by and he is gone
const LOST := 75.0                   ## too far behind: goes home
const WALK := 2.4
const SPRINT := 7.6
const FINDS := {&"rifle_ammo": 30, &"pistol_ammo": 24, &"shells": 10, &"scrap": 5, &"bandage": 2, &"canned_food": 1}

var mood := Mood.HOME
var home := Transform3D.IDENTITY
var petted := 0

var _player: Player
var _manager: ZombieManager
var _path := PackedVector3Array()
var _at := 0
var _replan := 0.0
var _bark := 0.0
var _sniff := 0.0
var _dig := 80.0
var _speed := 0.0
var _joy := 0.0


func _ready() -> void:
	add_to_group("dog")
	home = global_transform
	stride = 0.62
	cadence = 5.2
	assemble(["dog_body", "dog_head", "dog_leg", "dog_tail"], [Vector3(0, 0.64, -0.37), Vector3(0.07, 0.415, -0.21), Vector3(0.062, 0.415, 0.27), Vector3(0, 0.53, 0.32)], Color(1, 1, 1), 70.0)
	var it := Interactable.create(Vector3(0.7, 0.8, 0.9), Vector3.UP * 0.4, "Pet the dog")
	it.around_solid = true
	it.interacted.connect(func(_p: Player) -> void: pet())
	add_child(it)


func pet() -> void:
	petted += 1
	_joy = 4.0
	AudioManager.play_3d(PANT, global_position, -2.0, 0.05, 3.0, 16.0)
	if petted == 1:
		_player.role.add_xp(60)
		Events.notice.emit("The tag says GRAVY. He's coming with you", Events.NOTICE_ITEM)
	elif mood != Mood.FOLLOW:
		Events.notice.emit("Good boy. He's coming with you", Events.NOTICE_ITEM)
	mood = Mood.FOLLOW


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
		return
	var away := _player.global_position.distance_to(global_position)
	if away > 80.0 and mood == Mood.HOME:
		return
	_joy -= delta
	_bark -= delta
	match mood:
		Mood.HOME:
			_speed = 0.0
		Mood.FOLLOW:
			_follow(delta, away)
			_smell(delta)
			_look_for_things(delta, away)
		Mood.RUN_HOME:
			_walk(delta, home.origin, SPRINT)
			if global_position.distance_to(home.origin) < 1.0:
				mood = Mood.HOME
				global_transform = home
	var to := to_local(_player.global_position + Vector3.UP * 1.4)
	var yaw := atan2(-to.x, -to.z)
	var watch := away < 9.0 and absf(yaw) < 1.5
	head_turn = Vector2(clampf(to.y * 0.12, -0.2, 0.45) if watch else 0.0, clampf(yaw, -1.1, 1.1) if watch else 0.0)
	wag = 1.0 if _joy > 0.0 else 0.45 if watch and _speed < 1.0 else 0.0
	carry(delta, _speed, 1.0 if mood == Mood.HOME and _joy < 0.0 and away > 5.0 else 0.0)


func _follow(delta: float, away: float) -> void:
	if away > LOST or _player.health.is_dead():
		mood = Mood.RUN_HOME
		return
	if away > HEEL + (0.0 if _speed > 0.1 else 1.4):
		_walk(delta, _player.global_position, WALK if away < 5.0 else SPRINT)
	else:
		_speed = 0.0


## Barks towards what is coming. When there are too many of them he has somewhere else to be.
func _smell(delta: float) -> void:
	_sniff -= delta
	if _sniff > 0.0:
		return
	_sniff = 0.5
	var close := 0
	var nearest: Zombie = null
	var reach := NOSE
	for z in _manager.alive_zombies():
		var d := z.global_position.distance_to(global_position)
		close += int(d < 5.5)
		if d < reach:
			reach = d
			nearest = z
	if close >= BRAVE:
		mood = Mood.RUN_HOME
		AudioManager.play_3d(WHINE, global_position, 0.0, 0.05, 6.0, 40.0)
	elif nearest and _bark <= 0.0:
		_bark = randf_range(4.0, 8.0)
		AudioManager.play_3d(BARKS.pick_random(), global_position, -3.0, 0.05, 8.0, 55.0)
		if _speed < 0.5:
			var dir := nearest.global_position - global_position
			rotation.y = atan2(-dir.x, -dir.z)
		warned.emit()


func _look_for_things(delta: float, away: float) -> void:
	_dig -= delta
	if _dig > 0.0 or away > 6.0:
		return
	_dig = randf_range(110.0, 170.0)
	var id: StringName = FINDS.keys().pick_random()
	Pickup.spawn(get_tree().get_first_node_in_group("structure_root") as Node3D, Items.stack(id, FINDS[id]), global_position + Vector3.UP * 0.2)
	_joy = 5.0
	AudioManager.play_3d(BARKS[0], global_position, -8.0, 0.05, 6.0, 30.0)
	Events.notice.emit("Gravy found something", Events.NOTICE_ITEM)


func _walk(delta: float, to: Vector3, speed: float) -> void:
	_replan -= delta
	if _replan <= 0.0:
		_replan = 0.5
		_path = NavigationServer3D.map_get_path(_manager.nav_map, global_position, to, true)
		_at = 1
	while _at < _path.size() and Vector2(_path[_at].x - global_position.x, _path[_at].z - global_position.z).length() < 0.35:
		_at += 1
	if _at >= _path.size():
		_speed = 0.0
		return
	var way := _path[_at] - global_position
	var flat := Vector3(way.x, 0, way.z)
	_speed = move_toward(_speed, speed, delta * 14.0)
	rotation.y = rotate_toward(rotation.y, atan2(-flat.x, -flat.z), delta * 8.0)
	global_position = global_position.move_toward(_path[_at], _speed * delta)
