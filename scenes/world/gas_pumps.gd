## The pumps at the gas station. There is still some gas below them: one can at a time, for generators.
class_name GasPumps
extends Node3D

const PUMP := preload("res://assets/audio/generated/use_drink.wav")
const TANK := 900.0                  ## litres below the station
const OVERNIGHT := 300.0             ## comes back every night

var left := TANK

var _pumps: Array[Interactable] = []


static func of(tree: SceneTree) -> GasPumps:
	return tree.get_first_node_in_group("gas_pumps") as GasPumps


func _ready() -> void:
	name = "GasPumps"
	add_to_group("gas_pumps")
	for m: Node3D in get_tree().get_nodes_in_group("fuel_pump"):
		var it := Interactable.create(Vector3(2.6, 1.8, 1.4), m.global_position + Vector3.UP * 0.9, "")
		it.around_solid = true
		it.hold_time = 1.6
		it.interacted.connect(_crank.bind(it))
		add_child(it)
		_pumps.append(it)
	_update()
	Events.wave_cleared.connect(func(_wave: int) -> void: set_left(minf(left + OVERNIGHT, TANK)))


func _crank(player: Player, pump: Interactable) -> void:
	var can := Items.stack(GeneratorStructure.CAN)
	if left >= GeneratorStructure.CAN_LITRES and player.inventory.room_for(can) == 0:
		player.pick_up(can)                              # says what is wrong
	elif Net.guest:
		Net.town.crank(_pumps.find(pump))
	else:
		cranked(crank(_pumps.find(pump)))


## Host: somebody cranks. True if a can came out.
func crank(index: int) -> bool:
	if left < GeneratorStructure.CAN_LITRES or index < 0 or index >= _pumps.size():
		return false
	set_left(left - GeneratorStructure.CAN_LITRES)
	return true


## What came out of it, for the player at this computer.
func cranked(can: bool) -> void:
	var player := Party.me(get_tree())
	if not can:
		Events.notice.emit("Dry. It fills up overnight", Events.NOTICE_WARN)
		return
	player.pick_up(Items.stack(GeneratorStructure.CAN))
	AudioManager.play_3d(PUMP, player.global_position, 0.0, 0.05, 6.0, 30.0, 0.65)


func set_left(litres: float) -> void:
	left = litres
	_update()


func _update() -> void:
	for it in _pumps:
		it.prompt = "Fill a gas can  ·  %d litres left" % left if left >= GeneratorStructure.CAN_LITRES else "The pump is dry"
