## A bot plays zones from gate to gate: -- <zone,zone,...> [seed] [character]
extends Node

func _ready() -> void:
	var a := Game.args()
	Game.testing = true
	Game.run = Game.fresh()
	Game.run.seed = int(a[1]) if a.size() > 1 else 7
	if a.size() > 2:
		Game.character = StringName(a[2])
	var main: Node = load("res://src/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await main.ready
	var bad := 0
	for z: String in a[0].split(","):
		Game.run.hours = [true, true, true, true, true]
		var steps := int(z)
		Game.run.yard = {"bench": clampi(steps - 1, 0, 3), "locker": int(steps > 2), "kitchen": int(steps > 0), "tower": 0, "bunks": 0}
		await main.call("show_level", {"zone": steps, "seed": hash([Game.run.seed, steps]), "heat": 0, "serial": 1 + steps})
		var b := Bot.new()
		add_child(b)
		b.attach(Game.world)
		var w := Game.world
		var fine := await b.play()
		await get_tree().create_timer(0.5).timeout
		print("zone %d: %s in %d s, %d deaths, %d hits, %d kills, %d wrong, %d shifts, stuck %d, camera %d of %d frames in a wall, never nearer than %.2f" % [steps, "OUT" if fine else "FAILED", w.st.clock, b.stats.deaths, b.stats.hits, w.st.count.kills, w.st.count.wrong, w.st.count.shifts, b.stats.stuck, b.stats["camera in a wall"], b.stats.frames, b.stats["camera nearest"]])
		bad += int(not fine)
		b.queue_free()
	get_tree().quit(bad)
