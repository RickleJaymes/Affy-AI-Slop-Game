## The cars that still drive, at the places the map marks for them, and the pumps at the gas station,
## which have plenty left.
class_name MotorPool
extends Node3D

const PUMP := preload("res://assets/audio/generated/use_drink.wav")
const LOCKED_AFFY := "Affy's truck  ·  no gas in it"
const PER_CRANK := 20.0
const TANK := 900.0                  ## litres below the station
const OVERNIGHT := 300.0             ## comes back every night
const NEAR_PUMP := 6.5

var cars: Array[Vehicle] = []
var left := TANK

var _pumps: Array[Interactable] = []


static func of(tree: SceneTree) -> MotorPool:
	return tree.get_first_node_in_group("motor_pool") as MotorPool


## Affy's pickup, which nobody can take before his job is done.
static func affys(tree: SceneTree) -> Vehicle:
	var pool := of(tree)
	return pool.cars[pool.cars.find_custom(func(c: Vehicle) -> bool: return c.has_meta(&"affy"))] if pool else null


func _ready() -> void:
	name = "MotorPool"
	add_to_group("motor_pool")
	for m: Node3D in get_tree().get_nodes_in_group("car_spot"):
		var data := VehicleData.find(StringName(m.get_meta("kind")))
		var car := Vehicle.create(data, m.global_transform, m.get_meta("paint"))
		car.fuel = data.tank * float(m.get_meta("gas"))
		car.hull = data.hull * (0.6 + 0.35 * fposmod(m.position.x * 0.37, 1.0))
		if m.is_in_group("affy_pickup"):
			car.locked = LOCKED_AFFY
			car.set_meta(&"affy", true)
			car.hull = data.hull
		cars.append(car)
		add_child(car)
	for m: Node3D in get_tree().get_nodes_in_group("fuel_pump"):
		var it := Interactable.create(Vector3(2.6, 1.8, 1.4), m.global_position + Vector3.UP * 0.9, "")
		it.around_solid = true
		it.hold_time = 1.6
		it.interacted.connect(_crank.bind(it))
		add_child(it)
		_pumps.append(it)
	_update_pumps()
	Events.wave_cleared.connect(func(_wave: int) -> void:
		left = minf(left + OVERNIGHT, TANK)
		_update_pumps())


## Into the car at the pump, or into a can.
func _crank(player: Player, pump: Interactable) -> void:
	if Net.guest:
		if left > 0.0 and _car_at(pump.global_position) == null and player.inventory.room_for(Items.stack(Vehicle.CAN)) == 0:
			player.pick_up(Items.stack(Vehicle.CAN))         # says what is wrong
			return
		Net.town.crank(_pumps.find(pump))
		return
	if left <= 0.0:
		Events.notice.emit("Dry. It fills up overnight", Events.NOTICE_WARN)
		return
	var car := _car_at(pump.global_position)
	if car:
		left -= PER_CRANK
		car.add_fuel(PER_CRANK)
		Events.notice.emit("%s  ·  %d%% gas" % [car.data.display_name, roundi(car.fuel / car.data.tank * 100.0)], Events.NOTICE_ITEM)
	elif left >= Vehicle.CAN_LITRES:
		var can := Items.stack(Vehicle.CAN)
		if player.pick_up(can) == 0:
			return
		left -= Vehicle.CAN_LITRES
	else:
		Events.notice.emit("Not enough left for a can. Park a car next to it", Events.NOTICE_WARN)
		return
	AudioManager.play_3d(PUMP, pump.global_position, 0.0, 0.05, 6.0, 30.0, 0.65)
	_update_pumps()


func _car_at(at: Vector3) -> Vehicle:
	var near := cars.filter(func(c: Vehicle) -> bool:
		return not c.wrecked and c.fuel < c.data.tank - 1.0 and c.locked == "" and c.global_position.distance_to(at) < NEAR_PUMP)
	near.sort_custom(func(a: Vehicle, b: Vehicle) -> bool: return a.global_position.distance_to(at) < b.global_position.distance_to(at))
	return near[0] if not near.is_empty() else null


## Host: a guest cranks. Returns what comes out, see cranked().
func crank_for_friend(index: int) -> String:
	if left <= 0.0 or index < 0 or index >= _pumps.size():
		return ""
	var car := _car_at(_pumps[index].global_position)
	if car == null and left < Vehicle.CAN_LITRES:
		return "low"
	left -= PER_CRANK if car else Vehicle.CAN_LITRES
	AudioManager.play_3d(PUMP, _pumps[index].global_position, 0.0, 0.05, 6.0, 30.0, 0.65)
	_update_pumps()
	if car == null:
		return "can"
	car.add_fuel(PER_CRANK)
	return "%s  ·  %d%% gas" % [car.data.display_name, roundi(car.fuel / car.data.tank * 100.0)]


## Guest: what the host's pump gave.
func cranked(what: String) -> void:
	var player := Party.me(get_tree())
	match what:
		"":
			Events.notice.emit("Dry. It fills up overnight", Events.NOTICE_WARN)
		"low":
			Events.notice.emit("Not enough left for a can. Park a car next to it", Events.NOTICE_WARN)
		"can":
			player.pick_up(Items.stack(Vehicle.CAN))
		_:
			Events.notice.emit(what, Events.NOTICE_ITEM)
	AudioManager.play_3d(PUMP, player.global_position, 0.0, 0.05, 6.0, 30.0, 0.65)


func set_left(litres: float) -> void:
	left = litres
	_update_pumps()


func _update_pumps() -> void:
	for it in _pumps:
		it.prompt = "Crank the pump  ·  %d litres left" % left if left > 0.0 else "The pump is dry"


func save_state() -> Dictionary:
	return {"left": left, "tank": TANK, "cars": cars.map(func(c: Vehicle) -> Dictionary: return c.save_state())}


func load_state(s: Dictionary) -> void:
	left = s.left / float(s.get("tank", 90.0)) * TANK           # they used to hold only 90
	_update_pumps()
	for i in mini(cars.size(), s.cars.size()):
		cars[i].load_state(s.cars[i])
