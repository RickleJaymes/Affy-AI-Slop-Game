## Affy knows what is wrong with the truck. Somebody has to go and get the gas.
extends Job

const CANS := 3

enum Step { TALK, SEARCH, POUR }

var step := Step.TALK
var found := 0
var _cans := {}               # number -> Interactable


func _init() -> void:
	id = &"fuel"
	title = "Affy's truck"
	hint = "Talk to Affy"
	xp = 260
	reward = {&"turret": 1, &"medkit": 1, &"rifle_ammo": 120}
	once = true


func _begin() -> bool:
	if get_tree().get_first_node_in_group("affy_truck") == null or get_tree().get_nodes_in_group("gas_can").size() < CANS:
		return false
	for n: Npc in get_tree().get_nodes_in_group("npc"):
		if n.data.id == &"affy":
			_point("AFFY", n.global_position + Vector3.UP * 2.0)
	return way != null


## Somebody had a word with Affy (see JobBoard).
func talked() -> void:
	if step == Step.TALK:
		search()


## Three cans, scattered over the map.
func search() -> void:
	step = Step.SEARCH
	hint = "Find gas for the truck"
	way.active = false
	var spots := get_tree().get_nodes_in_group("gas_can")
	spots.shuffle()
	for i in CANS:
		_put_can(i, spots[i].global_position)


func _put_can(number: int, at: Vector3) -> void:
	var it := Interactable.create(Vector3(0.7, 0.8, 0.7), at + Vector3.UP * 0.3, "Take the gas can")
	add_child(it)
	var can := MeshInstance3D.new()
	can.mesh = ItemModel.mesh(Items.get_item(&"gas_can"))
	can.position.y = -0.3
	it.add_child(can)
	_cans[number] = it
	Waypoint.create(it, "GAS", COLOR, Vector3.UP * 0.5)
	it.interacted.connect(func(_by: Player) -> void:
		if remote:
			Net.plot.ask_job(self, &"take", number)
		else:
			act(&"take", number))


func act(what: StringName, number: int) -> void:
	if what == &"take" and _cans.has(number):
		_take_can(number)
		found += 1
		if found == CANS:
			_offer_truck()
	elif what == &"pour" and step == Step.POUR:
		run_truck(get_tree(), true)
		finish()


func _take_can(number: int) -> void:
	_cans[number].queue_free()
	_cans.erase(number)
	AudioManager.play_2d(Pickup.PICKUP_SOUND, -6.0)
	Events.notice.emit("Gas can %d of %d" % [CANS - _cans.size(), CANS], Events.NOTICE_ITEM)


func _offer_truck() -> void:
	step = Step.POUR
	hint = "Take the gas to Affy's truck and fill it up"
	var truck := MotorPool.affys(get_tree())
	var pour := Interactable.create(Vector3(2.6, 1.8, 5.6), truck.global_position + Vector3.UP * 0.9, "Fill the tank")
	pour.rotation.y = truck.global_rotation.y
	pour.around_solid = true
	pour.hold_time = 3.0
	pour.interacted.connect(func(_p: Player) -> void:
		if remote:
			Net.plot.ask_job(self, &"pour")
		else:
			act(&"pour", 0))
	add_child(pour)
	truck.offer(false)                       # or its own words get in the way
	pour.tree_exiting.connect(truck.offer.bind(true))
	way.active = true
	_point("AFFY'S TRUCK", truck.global_position + Vector3.UP * 2.2)


func _own() -> Dictionary:
	var cans := {}
	for number: int in _cans:
		cans[number] = _cans[number].position - Vector3.UP * 0.3
	return {"step": step, "cans": cans}


func _mirror(state: Dictionary) -> void:
	if step == Step.TALK and state.step >= Step.SEARCH:
		step = Step.SEARCH
		for number: int in state.cans:
			_put_can(number, state.cans[number])
	for number: int in _cans.keys():
		if not state.cans.has(number):
			_take_can(number)
	if state.step == Step.POUR and step != Step.POUR:
		_offer_truck()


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
