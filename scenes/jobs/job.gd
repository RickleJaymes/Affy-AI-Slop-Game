## A side job: something optional to do out in the town for experience and gear. Subclasses set the
## texts in _init, prepare the world in _begin and call finish() when it is done.
class_name Job
extends Node3D

const DONE_SOUND := preload("res://assets/audio/generated/craft_done.wav")
const COLOR := Color(0.45, 0.78, 0.86)

var id: StringName
var title := "Job"
var hint := ""                       ## what to do, one short line
var xp := 120
var reward := {}                     ## item id -> amount
var once := false                    ## at most one time per run
var is_done := false

var board: JobBoard
var player: Player
var manager: ZombieManager
var way: Waypoint
var remote := false                  ## the host's job, shown at a guest's (see NetPlot)

var _text := ""
var _share := -1.0


## False if the job isn't possible on this map.
func start(p_board: JobBoard) -> bool:
	board = p_board
	player = get_tree().get_first_node_in_group("player") as Player
	manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	return _begin()


func _begin() -> bool:
	return true


## Progress as text, e.g. "3 / 12".
func progress() -> String:
	return ""


## 0..1 for a bar, below 0 for none.
func fraction() -> float:
	return -1.0


# ---------------------------------------------------------------- with friends

## Host: everything guests need to show the same job.
func brief() -> Dictionary:
	return {"hint": hint, "label": way.label if way else "", "at": way.position.snappedf(0.5) if way else Vector3.ZERO, "marked": way != null and way.active,
			"text": progress(), "share": snappedf(fraction(), 0.01), "own": _own()}


## Host: what is special about this kind of job.
func _own() -> Dictionary:
	return {}


## Guest: the host's word on it.
func follow(state: Dictionary) -> void:
	hint = state.hint
	_text = state.text
	_share = state.share
	if state.label != "":
		_point(state.label, state.at)
		way.active = state.marked
	_mirror(state.own)


func _mirror(_state: Dictionary) -> void:
	pass


## Host: a guest did something for it.
func act(_what: StringName, _number: int) -> void:
	pass


func shown_text() -> String:
	return _text if remote else progress()


func shown_share() -> float:
	return _share if remote else fraction()


func finish() -> void:
	if is_done:
		return
	is_done = true
	for item: StringName in reward:
		var stack := Items.stack(item, reward[item])
		AmmoLuck.fit(stack, player, 1.0)
		player.pick_up(stack)
		if stack.count > 0:
			Pickup.spawn(get_tree().get_first_node_in_group("structure_root") as Node3D, stack, player.global_position)
	AudioManager.play_2d(DONE_SOUND, -4.0)
	Events.job_finished.emit(self)
	_cleanup()


## Remove what the job put into the world. By default everything below it.
func _cleanup() -> void:
	queue_free()


func _point(label: String, at: Vector3) -> void:
	if way == null:
		way = Waypoint.create(self, label, COLOR, at)
	way.label = label
	way.position = at


## A marker of this group: random, well away from the player but preferably not too far off.
## Where a crowd is to appear it has to be out of sight as well.
func _pick_place(group: String, crowd := false) -> Node3D:
	var spots := get_tree().get_nodes_in_group(group)
	if spots.is_empty():
		return null
	spots.shuffle()
	var far := spots.filter(func(m: Node3D) -> bool: return m.global_position.distance_to(player.global_position) > (55.0 if crowd else 35.0) \
			and (not crowd or SpawnScout.hidden(player, m.global_position)))
	if far.is_empty():
		return null if crowd else spots[0]
	far.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position))
	return far[randi() % maxi(1, far.size() * 2 / 3)]


func _strength() -> float:
	return 1.0 + 0.06 * GameState.wave


## Zombies who were always there, standing around `at`: they turn up while nobody is looking.
func _post_guards(count: int, at: Vector3, spread: float) -> void:
	while not SpawnScout.hidden(player, at, 40.0):
		await get_tree().create_timer(1.0, false).timeout
		if is_done or not is_inside_tree():
			return
	_spawn_zombies(count, at, spread)


## A group from somewhere out of sight, drawn to `at` or straight to the player.
func _send_zombies(count: int, at := Vector3.INF) -> void:
	var spawner := get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner
	for z in spawner.send(count, maxi(GameState.wave, 2), _strength(), not at.is_finite()):
		z.pinned = true
		if at.is_finite():
			z.hear(at)


## Zombies standing around `at`.
func _spawn_zombies(count: int, at: Vector3, spread: float) -> Array[Zombie]:
	var made: Array[Zombie] = []
	var spawner := get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner
	for i in count:
		var spot := at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * spread
		spot = NavigationServer3D.map_get_closest_point(manager.nav_map, spot)
		if spot.y > 0.6:
			spot = at
		var z := manager.spawn(spawner.config.pick(maxi(GameState.wave, 2)), spot, false, _strength())
		if z:
			z.pinned = true
			made.append(z)
	return made
