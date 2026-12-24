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
		can.mesh = ItemModel.mesh(Items.get_item(&"gas_can"))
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
	var truck := MotorPool.affys(get_tree())
	var pour := Interactable.create(Vector3(2.6, 1.8, 5.6), truck.global_position + Vector3.UP * 0.9, "Fill the tank")
	pour.rotation.y = truck.global_rotation.y
	pour.around_solid = true
	pour.hold_time = 3.0
	pour.interacted.connect(func(_p: Player) -> void:
		run_truck(get_tree(), true)
		finish())
	add_child(pour)
	truck.offer(false)                       # or its own words get in the way
	pour.tree_exiting.connect(truck.offer.bind(true))
	way.active = true
	_point("AFFY'S TRUCK", truck.global_position + Vector3.UP * 2.2)


## It runs, and Affy means it: from now on anybody may drive it.
static func run_truck(tree: SceneTree, just_filled := false) -> void:
	var truck := MotorPool.affys(tree)
	if truck == null:
		return
	truck.locked = ""
	if just_filled:
		truck.fuel = truck.data.tank
		truck.set_lights(true)
		AudioManager.play_3d(Vehicle.START, truck.global_position, 2.0, 0.0, 10.0, 80.0)
		Events.notice.emit("It runs! Affy says take it, just bring it back with gas in it", Events.NOTICE_ITEM)
	truck.update_options()


func progress() -> String:
	return "%d / %d" % [found, CANS] if step == Step.SEARCH else ""


func fraction() -> float:
	return float(found) / CANS if step == Step.SEARCH else -1.0
