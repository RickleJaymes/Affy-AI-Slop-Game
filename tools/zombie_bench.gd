## CPU benchmark: a hunting horde around the player, timed in real microseconds per frame.
## Run: godot --headless --fixed-fps 60 --path . -- --zombie-bench=60
## `--zombie-bench=60:base` puts the player inside a ring of walls the horde has to break.
## `--zombie-bench=60:fight` fires an automatic rifle into it all the time.
## With --fixed-fps nothing waits for vsync, so frame wall time = total CPU cost of a frame
## (scripts + physics + navigation, without rendering).
extends Node

const WARMUP_FRAMES := 60
const FRAMES := 900

var argument := "60"


func _ready() -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	player.health.invulnerable = true
	var manager := get_parent().get_node("Zombies") as ZombieManager
	while not manager.is_ready_to_spawn():
		await get_tree().physics_frame
	var config := (get_parent().get_node("WaveSpawner") as WaveSpawner).config
	for i in int(argument):
		var p := player.global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(10, 60)
		var kind := config.pick(6)
		while kind.special and kind.special.kind == SpecialData.Kind.BURST:     # they would blow up the crowd being measured
			kind = config.pick(6)
		manager.spawn(kind, p, true)
	if argument.ends_with(":base"):
		_build_base(player)
	if argument.ends_with(":fight"):
		player.inventory.add(Items.stack(&"rifle", 1))
		player.inventory.add(Items.stack(&"rifle_ammo", 900))
		player.weapons.equip(player.inventory.slots.find_custom(func(s: ItemStack) -> bool: return s != null and s.item.id == &"rifle"))
		Input.action_press("move_forward")
		Input.action_press("fire")
	for i in WARMUP_FRAMES:
		await get_tree().physics_frame
	var samples: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in FRAMES:
		await get_tree().physics_frame
		var now := Time.get_ticks_usec()
		samples.append((now - last) / 1000.0)
		last = now
	var total := 0.0
	for s in samples:
		total += s
	print("first 3 s: avg %.2f ms, max %.2f ms" % [_avg(samples.slice(0, 180)), samples.slice(0, 180).max()])
	print("last 3 s:  avg %.2f ms, max %.2f ms" % [_avg(samples.slice(-180)), samples.slice(-180).max()])
	samples.sort()
	print("zombie bench: %d alive, CPU per frame avg %.2f ms, p95 %.2f, p99 %.2f, max %.2f (budget at 60 fps: 16.67)" % [
			manager.alive_count, total / FRAMES, samples[int(FRAMES * 0.95)], samples[int(FRAMES * 0.99)], samples[-1]])
	App.quit(get_tree())


func _build_base(player: Player) -> void:
	var wall := Items.get_item(&"metal_wall").structure
	for i in 16:
		var yaw := i * TAU / 16.0
		var at := player.global_position * Vector3(1, 0, 1) + Vector3(0, 0, -5.0).rotated(Vector3.UP, yaw)
		Structure.spawn(get_tree().get_first_node_in_group("structure_root"), wall, Transform3D(Basis(Vector3.UP, yaw), at))


func _avg(values: Array[float]) -> float:
	return values.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / values.size()
