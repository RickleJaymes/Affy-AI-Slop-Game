## Affy knows what is wrong with the truck. Somebody has to go and get the gas.
extends Job

const CANS := 3

enum Step { TALK, SEARCH, POUR }

var step := Step.TALK
var found := 0
var _cans := {}               # Interactable -> Waypoint


func _init() -> void:
	id = &"fuel"
	title = "Affy's truck"
	hint = "Talk to Affy"
	xp = 260
	reward = {&"turret": 1, &"medkit": 1, &"rifle_ammo": 120}
	once = true


func _begin() -> bool:
	var truck := get_tree().get_first_node_in_group("affy_truck") as Node3D
	if truck == null or get_tree().get_nodes_in_group("gas_can").size() < CANS:
		return false
	for n: Npc in get_tree().get_nodes_in_group("npc"):
		if n.data.id == &"affy":
			n.talked.connect(func() -> void:
				if step == Step.TALK:
					search())
			_point("AFFY", n.global_position + Vector3.UP * 2.0)
	return way != null


## Three cans, scattered over the map.
func search() -> void:
	step = Step.SEARCH
	hint = "Find gas for the truck"
	way.active = false
	var spots := get_tree().get_nodes_in_group("gas_can")
	spots.shuffle()
	for i in CANS:
		var at: Vector3 = spots[i].global_position
		var it := Interactable.create(Vector3(0.7, 0.8, 0.7), at + Vector3.UP * 0.3, "Take the gas can")
		add_child(it)
		var can := MeshInstance3D.new()
		can.mesh = _can_mesh()
		can.position.y = -0.3
		it.add_child(can)
		_cans[it] = Waypoint.create(it, "GAS", COLOR, Vector3.UP * 0.5)
		it.interacted.connect(_take.bind(it))


func _take(_by: Player, it: Interactable) -> void:
	_cans.erase(it)
	it.queue_free()
	found += 1
	AudioManager.play_2d(Pickup.PICKUP_SOUND, -6.0)
	Events.notice.emit("Gas can %d of %d" % [found, CANS], Events.NOTICE_ITEM)
	if found < CANS:
		return
	step = Step.POUR
	hint = "Take the gas to Affy's truck and fill it up"
	var truck := get_tree().get_first_node_in_group("affy_truck") as Node3D
	var pour := Interactable.create(Vector3(2.6, 1.8, 5.6), truck.global_position + Vector3.UP * 0.9, "Fill the tank")
	pour.rotation.y = truck.global_rotation.y
	pour.around_solid = true
	pour.hold_time = 3.0
	pour.interacted.connect(func(_p: Player) -> void:
		run_truck(get_tree())
		finish())
	add_child(pour)
	way.active = true
	_point("AFFY'S TRUCK", truck.global_position + Vector3.UP * 2.2)


## It runs! Head lamps on for the rest of the game.
static func run_truck(tree: SceneTree) -> void:
	var truck := tree.get_first_node_in_group("affy_truck") as Node3D
	if truck == null:
		return
	for x: float in [-0.65, 0.65]:
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(x, 0.8, -2.55)
		lamp.light_color = Color(1.0, 0.86, 0.62)
		lamp.light_energy = 7.0
		lamp.spot_range = 22.0
		lamp.spot_angle = 32.0
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 80.0
		truck.add_child(lamp)
	var engine := AudioStreamPlayer3D.new()
	engine.stream = preload("res://assets/audio/generated/engine_idle.wav")
	engine.finished.connect(engine.play)
	engine.bus = AudioManager.EFFECTS
	engine.unit_size = 5.0
	engine.max_distance = 45.0
	truck.add_child(engine)
	engine.play()


func progress() -> String:
	return "%d / %d" % [found, CANS] if step == Step.SEARCH else ""


func fraction() -> float:
	return float(found) / CANS if step == Step.SEARCH else -1.0


static func _can_mesh() -> ArrayMesh:
	var k := MeshKit.new()
	var red := Color(0.5, 0.06, 0.03)
	k.block(Vector3(0.36, 0.42, 0.17), MeshKit.place(Vector3(0, 0.21, 0)), red, 0.2, 0.45, 0.03)
	for y: float in [0.13, 0.29]:
		k.block(Vector3(0.28, 0.05, 0.185), MeshKit.place(Vector3(0, y, 0)), red * 0.8, 0.2, 0.5, 0.01)
	k.rod(Vector3(-0.1, 0.42, 0), Vector3(-0.1, 0.49, 0), 0.014, red, 0.2, 0.5)
	k.rod(Vector3(0.08, 0.42, 0), Vector3(0.08, 0.49, 0), 0.014, red, 0.2, 0.5)
	k.rod(Vector3(-0.1, 0.485, 0), Vector3(0.08, 0.485, 0), 0.016, red, 0.2, 0.5)
	k.rod(Vector3(0.13, 0.4, 0), Vector3(0.2, 0.52, 0), 0.025, Color(0.7, 0.55, 0.1), 0.0, 0.6)
	return k.commit()
