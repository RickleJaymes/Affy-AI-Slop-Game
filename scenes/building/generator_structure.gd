## Runs the lamps and the wire fences around it as long as there is gas in it. Everything dead in the
## neighbourhood can hear it, too.
class_name GeneratorStructure
extends Structure

const REACH := 16.0                    ## metres
const LITRES := 60.0
const THIRST := 0.015                  ## litres per second: a can runs it for over twenty minutes
const HEARD := 26.0
const CAN := &"gas_can"
const CAN_LITRES := 20.0
const POUR := preload("res://assets/audio/generated/use_drink.wav")
const START := preload("res://assets/audio/generated/engine_start.wav")
const DEAD_ENGINE := preload("res://assets/audio/generated/engine_fail.wav")
const HUM := preload("res://assets/audio/generated/generator.wav")

var fuel := 20.0                       ## a new one comes with a can's worth
var running := false

var _hum := AudioStreamPlayer3D.new()
var _noise := 0.0
var _shown := -1                       # percentage on the sign


func _ready() -> void:
	super()
	add_to_group("generator")
	_hum.stream = HUM
	_hum.bus = AudioManager.EFFECTS
	_hum.unit_size = 4.5
	_hum.max_distance = 55.0
	_hum.volume_db = -5.0
	_hum.position.y = 0.5
	_hum.add_to_group(&"long_sound")
	add_child(_hum)


## Whether somewhere is supplied. Asked by the lamps and fences now and then.
static func powers(tree: SceneTree, at: Vector3) -> GeneratorStructure:
	for g: GeneratorStructure in tree.get_nodes_in_group("generator"):
		if g.running and g.global_position.distance_to(at) < REACH:
			return g
	return null


func switch(on: bool) -> void:
	running = on and fuel > 0.0
	_hum.playing = running
	_update_options()


## What a jolt from a fence costs.
func draw_off(litres: float) -> void:
	fuel = maxf(fuel - litres, 0.0)


func _physics_process(delta: float) -> void:
	if not running:
		return
	fuel = maxf(fuel - THIRST * delta, 0.0)
	_noise -= delta
	if _noise <= 0.0:
		_noise = 3.0
		if not Net.guest:
			Events.noise_emitted.emit(global_position, HEARD, self)
		model.shake()
	if fuel <= 0.0 and Net.guest:
		return
	if fuel <= 0.0:
		switch(false)
		Events.notice.emit("A generator ran out of gas", Events.NOTICE_WARN)
	elif ceili(fuel / LITRES * 100.0) != _shown:
		_update_options()


func _pour(player: Player) -> void:
	if player.inventory.count(CAN) == 0:
		Events.notice.emit("You need a gas can", Events.NOTICE_WARN)
		return
	player.inventory.take(CAN, 1)
	if Net.guest:
		Net.town.ask(self, &"fill")
	_fill()


func _fill() -> void:
	fuel = minf(fuel + CAN_LITRES, LITRES)
	AudioManager.play_3d(POUR, global_position, 0.0, 0.05, 5.0, 25.0, 0.7)
	_update_options()


## A half empty one isn't as good as new.
func dismantle(player: Player) -> void:
	if fuel < 15.0:
		health.health = minf(health.health, health.max_health * 0.85)
	super(player)


func _update_options() -> void:
	super()
	_shown = ceili(fuel / LITRES * 100.0)
	_interactable.prompt = "%s  ·  %d%% gas" % ["Switch off" if running else "Start the generator", _shown]
	if not _interactable.interacted.is_connected(_toggle):
		_interactable.interacted.connect(_toggle)
	if fuel < LITRES - 1.0:
		_interactable.add_option(&"reload", "Pour in a gas can", 1.0, _pour)


func _toggle(_player: Player) -> void:
	if fuel <= 0.0:
		AudioManager.play_3d(DEAD_ENGINE, global_position, -6.0, 0.05, 5.0, 30.0, 1.3)
		Events.notice.emit("No gas in it", Events.NOTICE_WARN)
		return
	if Net.guest:
		Net.town.ask(self, &"toggle")
		return
	AudioManager.play_3d(START, global_position, -6.0, 0.05, 5.0, 40.0, 1.35)
	switch(not running)


func save_state() -> Dictionary:
	return super().merged({"fuel": fuel, "running": running})


func load_state(s: Dictionary, role: PlayerRole) -> void:
	super(s, role)
	fuel = s.fuel
	switch(s.running)


func net_state() -> Dictionary:
	return super().merged({"fuel": ceilf(fuel), "running": running})


func show_state(s: Dictionary, live: bool) -> void:
	super(s, live)
	if absf(s.fuel - fuel) > 1.5 or s.fuel <= 0.0:
		fuel = s.fuel
	if s.running != running:
		if s.running and live:
			AudioManager.play_3d(START, global_position, -6.0, 0.05, 5.0, 40.0, 1.35)
		switch(s.running)
	else:
		_update_options()


func do_for_friend(what: StringName, amount: float) -> void:
	super(what, amount)
	if what == &"toggle":
		_toggle(null)
	elif what == &"fill":
		_fill()
