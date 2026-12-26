## Furniture and odds and ends that are worth something in pieces. Smash it: quick and loud. Or hold the
## key and take it apart: slow, and nobody hears. Placed by the map builder as markers, see Breakables.
class_name Breakable
extends StaticBody3D

const HIT_SOUND := preload("res://assets/audio/generated/structure_hit_wood.wav")
const BREAK_SOUND := preload("res://assets/audio/generated/wood_snap.wav")
const RIP_SOUND := preload("res://assets/audio/generated/cloth_rip.wav")
const METAL_SOUND := preload("res://assets/audio/generated/structure_hit_metal.wav")
const LOUD := 25.0                    ## how far breaking it is heard
const QUIET := 3.5
const TOOLS := {&"crowbar": 0.45, &"axe": 0.6, &"machete": 0.75}     ## in the backpack: less time

## what: name, health (0 = picked up, not smashed), seconds to take apart, gives [[item, least, most]]
const KINDS := {
	&"table": ["table", 150.0, 6.0, [[&"wood", 2, 3], [&"nails", 2, 4]]],
	&"chair": ["chair", 70.0, 3.5, [[&"wood", 1, 1], [&"nails", 0, 2]]],
	&"sofa": ["sofa", 140.0, 5.0, [[&"cloth", 2, 3], [&"wood", 0, 1]]],
	&"bed": ["bed", 160.0, 5.0, [[&"cloth", 2, 3], [&"scrap", 0, 1]]],
	&"pallet": ["pallet", 90.0, 4.5, [[&"wood", 1, 2], [&"nails", 3, 5]]],
	&"log": ["fallen branch", 110.0, 5.5, [[&"wood", 2, 3]]],
	&"junk": ["junk", 0.0, 3.0, [[&"scrap", 1, 2], [&"bottle", 0, 1], [&"tape", 0, 1]]],
	&"herbs": ["yarrow", 0.0, 1.2, [[&"herbs", 1, 2]]],
	&"hips": ["rose hips", 0.0, 1.4, [[&"berries", 2, 4]]],
	&"stones": ["stones", 0.0, 1.0, [[&"stone", 1, 3]]],
}
const GROWS: Array[StringName] = [&"herbs", &"hips", &"log", &"stones"]       ## there again another day

var kind := &"table"
var size := Vector3.ONE
var index := 0
var gone := false
var _health := 0.0
var _look: Node3D
var _use: Interactable
var _under: HideSpot


static func create(p_kind: StringName, p_size: Vector3, look: Node3D) -> Breakable:
	var b := Breakable.new()
	b.kind = p_kind
	b.size = p_size
	b._look = look
	b.add_child(look)
	return b


func _ready() -> void:
	collision_mask = 0
	collision_layer = Layers.WORLD if KINDS[kind][1] > 0.0 else 0
	set_meta(&"surface", &"wood")
	_health = KINDS[kind][1]
	if collision_layer:
		var shape := BoxShape3D.new()
		shape.size = size
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position.y = size.y * 0.5
		add_child(cs)
	_use = Interactable.create(size + Vector3.ONE * 0.12, Vector3.UP * size.y * 0.5, "", self)
	_use.prompt = ("Take apart the %s  (quiet)" if KINDS[kind][1] > 0.0 else "Gather %s") % KINDS[kind][0]
	_use.hold_time = KINDS[kind][2]
	_use.interacted.connect(_taken_apart)
	_use.focus_changed.connect(func(on: bool) -> void:
		if on:
			_use.hold_time = time_for(Party.me(get_tree())))
	add_child(_use)
	if kind == &"bed":
		_under = HideSpot.make(self, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.95, 0.0, 0.2)), "bed")
		_under.eyes = 0.3
		_under.collision_layer = 0              # by way of the bed itself
		_use.add_option(&"crouch", "Hide under it", 0.3, _hide)


## Out to the side where there is room, not into the wall.
func _hide(player: Player) -> void:
	var space := get_world_3d().direct_space_state
	var best := 0.0
	for s: float in [-1.0, 1.0]:
		var from := global_transform * Vector3(0, 0.3, 0.2)
		var ask := PhysicsRayQueryParameters3D.create(from, global_transform * Vector3(s * 4.0, 0.3, 0.2), Layers.WORLD, [get_rid()])
		var hit := space.intersect_ray(ask)
		var room := from.distance_to(hit.position) if hit else 4.0
		if room > best:
			best = room
			_under.transform = Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(s * 0.95, 0.9, 0.2))
	_under.enter(player)


## Something lies on it that matters: it stays.
func keep() -> void:
	_health = INF
	_use.queue_free()


## Seconds it takes this person, with what is in the pack.
func time_for(player: Player) -> float:
	var t: float = KINDS[kind][2]
	if KINDS[kind][1] > 0.0:
		var best := 1.0
		for id: StringName in TOOLS:
			if player.inventory.count(id) > 0:
				best = minf(best, TOOLS[id])
		t *= best
	return t / player.role.mult(&"scrap_speed")


func _taken_apart(player: Player) -> void:
	_give(player)
	Events.noise_emitted.emit(global_position, QUIET, player)
	AudioManager.play_3d(RIP_SOUND, global_position, -10.0, 0.1, 3.0, 12.0)
	Net.town.taken(index)


## A blow with something. True if that was the end of it.
func strike(damage: float, player: Player) -> bool:
	if gone or KINDS[kind][1] <= 0.0:
		return false
	_health -= damage
	Events.noise_emitted.emit(global_position, LOUD * 0.6 * player.role.mult(&"noise"), player)
	AudioManager.play_3d(HIT_SOUND, global_position, -1.0, 0.12, 7.0, 45.0)
	if _look.is_inside_tree():
		var tw := _look.create_tween()
		tw.tween_property(_look, "rotation:x", 0.05, 0.05)
		tw.tween_property(_look, "rotation:x", 0.0, 0.09)
	if _health > 0.0:
		return false
	_give(player)
	Events.noise_emitted.emit(global_position, LOUD * player.role.mult(&"noise"), player)
	Net.town.taken(index)
	return true


func _give(player: Player) -> void:
	var more := player.role.mult(&"scrap_yield")
	for entry: Array in KINDS[kind][3]:
		var n := randi_range(entry[1], entry[2])
		n = floori(n * more) + int(randf() < fposmod(n * more, 1.0))
		if n > 0:
			var stack := Items.stack(entry[0], n)
			player.pick_up(stack)
			if stack.count > 0:
				Net.loot.drop(stack, player.global_position)
	player.role.add_xp(3)


## In pieces, for everybody. `live` = somebody just did it.
func vanish(live: bool) -> void:
	if gone:
		return
	gone = true
	if live and KINDS[kind][1] > 0.0:
		AudioManager.play_3d(BREAK_SOUND, global_position, -2.0, 0.08, 7.0, 50.0)
		for i in 3:
			Fx.impact(global_position + Vector3(randf_range(-0.3, 0.3), size.y * (0.3 + i * 0.25), randf_range(-0.3, 0.3)), Vector3.UP, &"wood", false)
	if _under:
		_under.leave()
	_show(false)


func grow_back() -> void:
	if gone:
		gone = false
		_health = KINDS[kind][1]
		_show(true)


func _show(on: bool) -> void:
	visible = on
	collision_layer = Layers.WORLD if on and KINDS[kind][1] > 0.0 else 0
	if not is_instance_valid(_use):
		return
	_use.process_mode = PROCESS_MODE_INHERIT if on else PROCESS_MODE_DISABLED
	_use.monitorable = on
	_use.collision_layer = Layers.INTERACTABLE if on else 0
