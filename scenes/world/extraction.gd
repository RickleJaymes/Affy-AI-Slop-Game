## The way out of town. After the last wave the landing zone opens: call the helicopter, hold the
## field until it is down, and climb in.
class_name Extraction
extends Node3D

## The helicopter has been called, and the horde with it.
signal called
## The player stayed behind; it can be called again.
signal reopened
signal landed

enum State { CLOSED, OPEN, CALLED, LANDED, GONE }

const WAIT := 75.0
const FLIGHT := 16.0              ## the helicopter is in sight for this long before it lands
const COLOR := Color(0.55, 0.85, 0.4)

var state := State.CLOSED
var time_left := 0.0
var spawner: WaveSpawner

var _pad := Vector3.ZERO
var _way: Waypoint
var _radio: Interactable
var _door: Interactable
var _heli: Helicopter
var _flare: Node3D
var _player: Player


func _ready() -> void:
	add_to_group("extraction")
	Events.wave_cleared.connect(func(wave: int) -> void:
		if state == State.CLOSED and spawner.config.last_wave > 0 and wave >= spawner.config.last_wave:
			open())


static func create(parent: Node, p_spawner: WaveSpawner) -> Extraction:
	var place := parent.get_tree().get_first_node_in_group("extraction_pad") as Node3D
	if place == null:
		return null
	var e := Extraction.new()
	e.name = "Extraction"
	e.spawner = p_spawner
	e._pad = place.global_position * Vector3(1, 0, 1)
	parent.add_child(e)
	return e


func open() -> void:
	state = State.OPEN
	_player = get_tree().get_first_node_in_group("player") as Player
	_way = Waypoint.create(self, "LANDING ZONE", COLOR, _pad + Vector3.UP * 2.0)
	var box := get_tree().get_first_node_in_group("extraction_radio") as Node3D
	var at := box.global_position if box else _pad + Vector3(8, 0, 0)
	_radio = Interactable.create(Vector3(1.2, 1.6, 1.2), at + Vector3.UP * 0.8, "Call the helicopter")
	_radio.hold_time = 1.5
	_radio.around_solid = true       # the table it stands on
	_radio.interacted.connect(func(_p: Player) -> void:
		if Net.guest:
			Net.plot.way_out(&"call")
		else:
			call_helicopter())
	add_child(_radio)
	Events.extraction_open.emit()


func pad() -> Vector3:
	return _pad


func call_helicopter() -> void:
	if state != State.OPEN:
		return
	if not Net.guest:
		Net.plot.way_out(&"call")
	state = State.CALLED
	time_left = WAIT
	_radio.queue_free()
	if spawner.clock:
		spawner.clock.running = false       # the sky holds its breath
	spawner.start_siege(spawner.config.max_alive * 7 / 10)
	_flare = _make_flare()
	Events.notice.emit("Helicopter on its way. Hold the landing zone!", Events.NOTICE_WARN)
	called.emit()


func _physics_process(delta: float) -> void:
	if state != State.CALLED:
		return
	time_left = maxf(time_left - delta, 0.0)
	if _heli == null and time_left <= FLIGHT:
		_heli = Helicopter.new()
		add_child(_heli)
		_heli.landed.connect(_on_landed)
		_heli.arrive(_pad, FLIGHT)


func _on_landed() -> void:
	state = State.LANDED
	time_left = 0.0
	SkillFx.dust(self, _pad, 7.0)
	_way.label = "GET ON BOARD"
	_door = Interactable.create(Vector3(5.0, 2.6, 5.0), _pad + Vector3.UP * 1.3, "Get on board")
	_door.hold_time = 0.7
	_door.around_solid = true
	_door.interacted.connect(func(_p: Player) -> void:
		if Net.guest:
			Net.plot.way_out(&"board")
		else:
			board())
	add_child(_door)
	landed.emit()


## Guest: the host's helicopter does this now.
func follow(what: StringName) -> void:
	match what:
		&"call":
			if state == State.OPEN:
				call_helicopter()
		&"board":
			if state == State.CALLED:       # a moment behind
				if _heli:
					_heli.queue_free()
				_heli = Helicopter.new()
				add_child(_heli)
				_heli.arrive(_pad, 0.05)
				_on_landed()
			if state == State.LANDED:
				_take_off()
		&"stay":
			stay()


## The run is won. The player watches the town shrink; GameOver shows the result. Nobody is left
## behind: whoever is down or far off gets picked up as well.
func board() -> void:
	if state != State.LANDED or not Net.active and _player.health.is_dead():
		return
	Net.plot.way_out(&"board")
	_take_off()


func _take_off() -> void:
	state = State.GONE
	if _player.vehicle:
		_player.vehicle.leave(true)
	for mate: Teammate in get_tree().get_nodes_in_group("teammate"):
		mate.visible = false
	_door.queue_free()
	_way.queue_free()
	_flare.queue_free()
	_player.health.damage_scale = 0.0
	_player.visible = false
	_player.menu_open = true
	_player.flashlight.set_on(false)
	_heli.leave(11.0)
	GameState.running = false
	Events.extracted.emit()


## The player would rather stay. The helicopter can be called again after the next night.
func stay() -> void:
	if not Net.guest:
		Net.plot.way_out(&"stay")
	state = State.CLOSED
	for mate: Teammate in get_tree().get_nodes_in_group("teammate"):
		mate.visible = true
	if _heli:
		_heli.queue_free()
		_heli = null
	_player.visible = true
	_player.menu_open = false
	_player.health.damage_scale = _player.role.mult(&"damage_taken")
	GameState.running = true
	if spawner.clock:
		spawner.clock.running = true
	spawner.end_siege()
	reopened.emit()


func _make_flare() -> Node3D:
	var n := Node3D.new()
	n.position = _pad + Vector3(3.5, 0.1, 3.5)
	add_child(n)
	var smoke := Fx.make_cloud([Color(0.3, 0.75, 0.2, 0.5), 50, 1.8, 2.2], 6.0, 14.0)
	smoke.one_shot = false
	smoke.explosiveness = 0.0
	(smoke.process_material as ParticleProcessMaterial).gravity = Vector3(0.4, 1.0, 0.2)
	smoke.visibility_aabb = AABB(Vector3(-10, -2, -10), Vector3(20, 28, 20))
	smoke.emitting = true
	n.add_child(smoke)
	var light := OmniLight3D.new()
	light.light_color = Color(0.4, 1.0, 0.3)
	light.light_energy = 3.0
	light.omni_range = 16.0
	light.position.y = 0.6
	n.add_child(light)
	return n
