## Decides when loot appears: loose items at the start, zombie drops, and restocking after waves.
class_name LootDirector
extends Node3D

@export var ground_table: LootTable
@export_range(0, 1) var ground_chance := 0.7          ## at the start of a run
@export_range(0, 1) var ground_restock := 0.35        ## per empty spot after each wave
@export var drop_lifetime := 150.0
@export var max_drops := 30                           ## oldest zombie drops vanish beyond this

const WEAPONS_KEPT := 0.2          ## of the weapons the dead would have on them; what they load them with stays

var _spots := {}                  # Marker3D -> Pickup (or null once taken)
var _drops: Array = []
var _saved := {}                  # what lay around when the run was saved


func _ready() -> void:
	if Net.guest:                # it is the host's loot
		Events.wave_cleared.connect(func(_wave: int) -> void: Events.notice.emit("Some places are worth searching again", Events.NOTICE_INFO))
		return
	Events.zombie_killed.connect(_on_zombie_killed)
	Events.wave_cleared.connect(func(_wave: int) -> void: restock())
	_place_initial.call_deferred()


## Refills some searched containers and empty ground spots. Returns how many.
func restock() -> int:
	var refilled := 0
	for c: LootContainer in get_tree().get_nodes_in_group("loot_container"):
		refilled += int(c.try_restock())
	_fill_spots(ground_restock)
	if refilled > 0:
		Events.notice.emit("Some places are worth searching again", Events.NOTICE_INFO)
	return refilled


func _place_initial() -> void:
	await get_tree().physics_frame   # the ground must exist in the physics world
	for m in get_tree().get_nodes_in_group("loot_spawn"):
		_spots[m] = null
	if _saved.is_empty():
		_fill_spots(ground_chance)
	else:
		_put_back()


func _fill_spots(chance: float) -> void:
	for m: Node3D in _spots:
		if is_instance_valid(_spots[m]) or randf() > chance:
			continue
		var table := ground_table
		if m.has_meta("loot") and randf() < 0.7:         # things from the shop itself
			table = load("res://resources/loot/%s.tres" % m.get_meta("loot"))
		var beside := Vector3.ZERO
		for stack in table.roll():
			_spots[m] = Net.loot.drop(stack, m.global_position + beside)
			beside += Vector3(0.32, 0, 0.12)


func _on_zombie_killed(data: ZombieData, _headshot: bool, pos: Vector3) -> void:
	if data.loot == null or randf() > data.loot_chance:
		return
	var player := Party.random(get_tree())
	for stack in data.loot.roll():
		if stack.item.is_weapon() and randf() > WEAPONS_KEPT:
			continue
		AmmoLuck.fit(stack, player)
		var offset := Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5))
		_drops.append(Net.loot.drop(stack, pos + offset, drop_lifetime))
	_drops = _drops.filter(func(p: Variant) -> bool: return is_instance_valid(p))
	while _drops.size() > max_drops + 10 * (Net.headcount() - 1):
		_drops.pop_front().queue_free()


# ---------------------------------------------------------------- saving

func save_state() -> Dictionary:
	var numbers := {}                  # pickup -> which spot it lies at
	var number := 0
	for m: Node3D in _spots:
		if is_instance_valid(_spots[m]):
			numbers[_spots[m]] = number
		number += 1
	var list := []
	for p: Pickup in get_tree().get_nodes_in_group("pickup"):
		if not p.is_queued_for_deletion():
			list.append([p.stack.save_state(), p.global_position, numbers.get(p, -1), p.lifetime > 0.0])
	return {"pickups": list}


func load_state(s: Dictionary) -> void:
	_saved = s


func _put_back() -> void:
	var spots := _spots.keys()
	for entry: Array in _saved.pickups:
		var stack := ItemStack.from_state(entry[0])
		if stack == null:
			continue
		var p := Net.loot.drop(stack, entry[1], drop_lifetime if entry[3] else 0.0)
		if entry[2] >= 0 and entry[2] < spots.size():
			_spots[spots[entry[2]]] = p
		elif entry[3]:
			_drops.append(p)
