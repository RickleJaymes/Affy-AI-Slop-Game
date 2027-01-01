## How dangerous is a fight? So and so many of the dead at once against somebody who only hits, or who also shoves and rolls:
## -- <weapon 0-3> <kind>
extends Node

func _ready() -> void:
	var a := Game.args()
	Game.testing = true
	Game.run = Game.fresh()
	Game.run.yard = {"bench": int(a[0]), "locker": 0, "kitchen": 0, "tower": 0, "bunks": 0}
	var main: Node = load("res://src/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await main.ready
	await main.call("show_level", {"zone": 0, "seed": 11, "heat": 0, "serial": 3})
	var w := Game.world
	var p := w.player
	p.bot = true
	var bot := Bot.new()                                     # only its way of fighting is used
	bot.w = w
	bot.p = p
	var start := p.position
	for c in w.plan.size * w.plan.size:
		var room: int = w.plan.room_of(c)
		if room >= 0 and w.plan.rooms[room].kind == "gate":
			start = w.plan.middle(c)
	for clever: bool in [false, true] if a.size() < 4 else [a[3] == "1"]:
		for n: int in [1, 2, 3, 4, 6] if a.size() < 3 else [int(a[2])]:
			var won := 0
			var lost := 0.0
			var time := 0.0
			for trial in 10:
				w.horde._slots.clear()
				for d: Dead in w.horde.all.values():
					d.free()
				w.horde.all.clear()
				p.state = Player.UP
				p.position = start
				p.hp = p.hp_most
				p.stamina = 100.0
				p.items.bandage = 0
				for i in n:
					w.horde.wake(w.horde.spawn(w.safe_spot(start + Vector3(4.0 + randf(), 0, 0).rotated(Vector3.UP, i * 0.9 + randf() * 0.4)), int(a[1])), 1)
				var t := 0.0
				while t < 45.0 and p.state == Player.UP and w.horde.all.values().any(func(d: Dead) -> bool: return d.is_up() or d.state == Dead.FLOOR):
					await get_tree().physics_frame
					var delta := get_physics_process_delta_time()
					t += delta
					p.bot_move = Vector3.ZERO
					if clever:
						bot._defend(delta)
					else:
						var near := w.horde.in_front(p.position, Vector3.FORWARD, 4.0, -2.0)
						if not near.is_empty():
							var to := near[0].position - p.position
							p.cam.yaw = lerp_angle(p.cam.yaw, atan2(-to.x, -to.z), 1.0 - exp(-14.0 * delta))
							if to.length() < 2.4:
								p.strike(false)
				won += int(p.state == Player.UP)
				lost += p.hp_most - maxf(p.hp, 0.0) if p.state == Player.UP else p.hp_most
				time += t
			print("%s against %d: wins %d of 10, loses %d of %d health, %d s" % ["fights well" if clever else "only hits  ", n, won, lost / 10.0, p.hp_most, time / 10.0])
	get_tree().quit()
