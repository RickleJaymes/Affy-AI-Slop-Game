## Bots play a map and say how it went.
## godot --headless --fixed-fps 60 --path . res://tools/play.tscn -- map=detour seed=3 hard=1 skill=0.6 team=4 style=lead|idle|runaway linger=1 secs=900 every=15
extends Node

var w: World
var opt := {"map": "proving", "seed": "3", "hard": "1", "skill": "0.55", "team": "4", "style": "lead", "secs": "600", "every": "20", "hold": "40", "god": "0", "stuck": "45"}
var _best := 0.0
var _still := 0.0
var _snaps: Array = []
var t := 0.0
var said := 0.0
var worst := 0.0
var slow := 0
var frames := 0
var spent := 0.0
var _last := 0
var stats := {"most alive": 0, "most hunting": 0, "grabs": 0, "downs": 0, "deaths": 0}
var _phase := -1
var _since := 0.0
var _count := [0, 0, 0]
var breaks: Array = []                  ## every RELAX: how long, how far the team went, how calm it was
var wrong := {}                         ## what must not happen while there's a break
var most_gap := 0.0                     ## longest time without a horde, an event or a break


func _enter_tree() -> void:
	Game.testing = true


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	Game.character = &"rick"
	Game.run = {"hard": int(opt.hard), "friendly": false, "bots": [&"affy", &"bunny", &"tdog", &"lapper", &"moist", &"bd"].slice(0, int(opt.team) - 1)}
	w = World.new()
	add_child(w)
	Game.world = w
	var t0 := Time.get_ticks_msec()
	w.build({"map": StringName(opt.map), "seed": int(opt.seed), "hard": int(opt.hard), "serial": 1})
	print("built in %d ms, route %d m, %d polygons, %d hides, %d finds" % [Time.get_ticks_msec() - t0, w.level.length, w.nav.mesh.get_polygon_count() if w.nav.mesh else 0, w.level.hides.size(), w.level.finds.size()])
	for pid: int in w.mine:
		var p: Player = w.mine[pid]
		if p.brain == null:
			p.brain = Bot.new()
			p.brain.setup(p)
			p.brain.lead = true
		p.brain.skill = float(opt.skill)
		p.god = opt.god == "1"
		if pid == 1 and opt.style == "runaway":
			p.brain.style = "runaway"
	if opt.has("gate"):                                  # straight into the fight at the gate
		w.st.start = 1
		w.level.s.fuel = [1, 1]
		w.level.s.poured = 2
		var i := 0
		for pid: int in w.mine:
			(w.mine[pid] as Player).position = Vector3(-3 + i * 2, 0.1, -203 + i % 2)
			(w.mine[pid] as Player).yaw = PI * (i % 2)
			i += 1
		w.director.on = true
		Net.tell.call_deferred("stage", [1, 1])
		Net.tell.call_deferred("stage", [2, 1])
	if opt.has("put"):                                   # somewhere on the way: put=x,y,z [stage=n]
		var q := String(opt.put).split_floats(",")
		w.st.start = 1
		for pid: int in w.mine:
			(w.mine[pid] as Player).position = Vector3(q[0], q[1] + 0.1, q[2]) + Vector3(absi(pid) % 4 * 0.9, 0, absi(pid) / 4 * 0.9)
			w.people[pid].at = (w.mine[pid] as Player).position
			w.people[pid].along = w.level.along(w.people[pid].at, -1.0)
		w.director.on = true
	if opt.has("stage"):
		for n in range(1, int(opt.stage) + 1):
			Net.tell.call_deferred("stage", [n, 1])
	_last = Time.get_ticks_usec()


## Pictures of it as a player sees it: snap=<folder/prefix> snaps=12,20,30.5 (seconds)
func _process(_delta: float) -> void:
	if not opt.has("snap") or w == null or w.player == null or w.player.cam == null:
		return
	w.player.cam.yaw = lerp_angle(w.player.cam.yaw, w.player.yaw, 0.4)
	w.player.cam.pitch = lerpf(w.player.cam.pitch, w.player.pitch, 0.4)
	if _snaps.is_empty():
		_snaps = Array(String(opt.get("snaps", "10,20,30")).split_floats(","))
	if opt.has("scores"):
		w.hud.draw.scores = true
	if t >= _snaps[0]:
		get_viewport().get_texture().get_image().save_png("%s%03d.png" % [opt.snap, int(_snaps[0])])
		_snaps.pop_front()
		if _snaps.is_empty():
			get_tree().quit()


func _physics_process(delta: float) -> void:
	if w == null or w.director == null:
		return
	var now := Time.get_ticks_usec()
	if t > 1.0:
		var ms := (now - _last) / 1000.0
		spent += ms
		frames += 1
		worst = maxf(worst, ms)
		if ms > 16.0:
			slow += 1
	_last = now
	t += delta
	stats["most alive"] = maxi(stats["most alive"], w.horde.count())
	stats["most hunting"] = maxi(stats["most hunting"], w.horde.hunting())
	_watch()
	if w.director.phase != _phase:
		_phase = w.director.phase
		print("%6.1f  -> %s" % [w.clock, Director.PHASES[_phase]])
	if opt.style == "idle" and w.director.lead > float(opt.hold):
		w.player.brain.style = "idle"
	if opt.has("linger"):                                  # people look around and patch themselves up when it's quiet; bots just run on
		w.player.brain.style = "idle" if w.director.phase == Director.RELAX and w.director.event.is_empty() else "lead"
	if t > said:
		said += float(opt.every)
		var line := "%6.1f %-8s stress %s  front %3d back %3d  alive %2d hunting %2d  form %+.2f |" % [w.clock, Director.PHASES[w.director.phase], ",".join(w.people.values().map(func(p: Survivor) -> String: return "%.1f" % p.stress)), w.director.lead, w.director.tail, w.horde.count(), w.horde.hunting(), w.director.form]
		for p: Survivor in w.people.values():
			line += " %s%d%s(%d,%d,%d)" % [String(p.who)[0], p.hp, ["", "D", "H", "X", "W"][p.state] + ("g" if p.held_by else ""), p.at.x, p.at.y, p.at.z]
		print(line)
		if opt.has("zeds"):
			for id: int in w.horde.all:
				var z: Zed = w.horde.all[id]
				if z.hunts:
					print("    %d kind %d state %d at %.1v prey %d stuck %.1f way %d/%d next %s link %s" % [id, z.kind, z.state, z.at, z.prey, z.stuck, z.step_i if "step_i" in z else -1, z.way.size() if "way" in z else -1, str(z.way).left(160) if "way" in z else "", z.link])
	if w.director.lead > _best + 1.0 or not w.director.event.is_empty():
		_best = maxf(_best, w.director.lead)
		_still = 0.0
	_still += delta
	if _still > float(opt.stuck) and opt.style != "idle":
		print("STUCK")
		for p: Survivor in w.people.values():
			if w.mine.has(p.pid):
				var b: Bot = w.mine[p.pid].brain
				print("  %s at %.1v job %s goal %.1v near %.1f thing %s step %d of %s move %.1v vel %.1v yaw %.1f climb %.2f" % [p.who, p.at, b._job, b._goal, b._near, b._thing.what if is_instance_valid(b._thing) else "-", b._i, str(b._way).left(260), b.move, w.mine[p.pid].velocity, w.mine[p.pid].yaw, w.mine[p.pid]._climb])
		_report()
		return
	if w.over or t > float(opt.secs):
		_report()


## The rules of a break, looked at in every step.
func _watch() -> void:
	var d := w.director
	var special := w.horde.specials().filter(func(z: Zed) -> bool: return z.kind < Zed.CARL).size()
	var awake := 0
	for z: Zed in w.horde.all.values():
		awake += 1 if z.hunts else 0
	var now := [d.hordes, special, awake]
	if _phase in [Director.FADE, Director.RELAX] and d.phase == _phase and d.event.is_empty():
		for i in 3:
			if now[i] > _count[i]:
				var k := "%s in %s" % [["horde", "special", "hunter"][i], Director.PHASES[_phase]]
				wrong[k] = wrong.get(k, 0) + 1
	_count = now
	if d.phase != _phase:
		if _phase == Director.RELAX:
			breaks.append("%ds/%dm/%.1f" % [w.clock - _since, d.lead - d.relax_from, d.stress()])
			if w.clock - _since > d.value("relax_max") + 16.0 or w.clock - _since < d.value("relax_min") - 1.0 and d.lead - d.relax_from <= d.value("relax_push") and d.event.is_empty() and d.alarms == 0:
				wrong["length"] = wrong.get("length", 0) + 1
		if _phase == Director.PEAK and (w.clock - _since > d.value("peak_max") + 0.2 or w.clock - _since < d.value("peak_min") - 0.2):
			wrong["peak"] = wrong.get("peak", 0) + 1
		if _phase == Director.PEAK and d.phase != Director.FADE or _phase == Director.FADE and d.phase != Director.RELAX and d.event.is_empty():
			wrong["order"] = wrong.get("order", 0) + 1
		_since = w.clock


func _report() -> void:
	set_physics_process(false)
	var d := w.director
	print("RESULT %s after %ds, %d%% of the way" % [("MADE IT" if w.level.s.get("stage", 0) == 6 else "all dead") if w.over else "time's up", w.clock, 100.0 * d.lead / w.level.length])
	for p: Survivor in w.people.values():
		print("  %-6s %s" % [p.who, w.st.score.get(p.pid, {})])
	print("hordes %d  spawned %d  in view %d  too close %d  paths asked %d  %s" % [d.hordes, d.spawned, d.in_view, d.too_close, w.nav.asked, stats])
	print("BREAKS %d %s   broken rules: %s" % [breaks.size(), " ".join(breaks), wrong if not wrong.is_empty() else "none"])
	print("step: %.2f ms on average, worst %.1f, %d of %d over 16 ms" % [spent / maxf(frames, 1), worst, slow, frames])
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()
