## Big centred announcements: nightfall, dawn, waves. They slide open, hold and fade.
extends Control

var _title := ""
var _sub := ""
var _tone := HudDraw.BONE
var _open := 0.0
var _tween: Tween


func _ready() -> void:
	modulate.a = 0.0
	Events.wave_started.connect(func(wave: int, _count: int) -> void:
		if not _has_clock():
			return
		var last := _last_wave()
		if wave == last:
			announce("THE LAST NIGHT", "Live through this one and a helicopter can reach you.", HudDraw.RED)
		else:
			announce("NIGHT %d" % wave + (" OF %d" % last if wave < last else ""), "They are coming. Hold out until dawn.", HudDraw.RED))
	Events.extraction_open.connect(func() -> void: _announce_later("WAY OUT", "Get to the landing zone and call the helicopter.", Color(0.6, 0.88, 0.45)))
	Events.job_finished.connect(func(job: Job) -> void: announce("JOB DONE", "%s   +%d XP" % [job.title, job.xp], Job.COLOR))
	Events.special_met.connect(func(data: ZombieData) -> void: announce(data.tip.get_slice(":", 0), data.tip.get_slice(":", 1).strip_edges(), Color(1.0, 0.62, 0.25)))
	Events.boss_appeared.connect(func(z: Zombie) -> void: announce(z.data.display_name.to_upper(), "He ran the mill. Now he runs the horde.", HudDraw.RED))
	Events.day_started.connect(func(day: int) -> void: announce("DAY %d" % day, "You made it. Scavenge, eat, rebuild.", HudDraw.AMBER))
	Events.wave_started.connect(func(wave: int, _count: int) -> void:
		if not _has_clock():
			announce("WAVE %d" % wave, "", HudDraw.RED))
	Events.wave_cleared.connect(func(wave: int) -> void:
		if not _has_clock():
			announce("WAVE %d CLEARED" % wave, "", HudDraw.AMBER)
		elif _clock().is_night:
			announce("HORDE DEFEATED", "The rest of the night is yours.", HudDraw.AMBER))


func _last_wave() -> int:
	return (get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner).config.last_wave


## After whatever is on screen right now.
func _announce_later(title: String, sub: String, tone: Color) -> void:
	await get_tree().create_timer(4.2, false).timeout
	announce(title, sub, tone)


func _clock() -> DayNight:
	return get_tree().get_first_node_in_group("day_night") as DayNight


func _has_clock() -> bool:
	return _clock() != null


func announce(title: String, sub: String, tone: Color) -> void:
	_title = title
	_sub = sub
	_tone = tone
	if _tween:
		_tween.kill()
	_open = 0.0
	_tween = create_tween()
	_tween.set_parallel()
	_tween.tween_property(self, "modulate:a", 1.0, 0.35)
	_tween.tween_property(self, "_open", 1.0, 0.8).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_interval(2.6)
	_tween.chain().tween_property(self, "modulate:a", 0.0, 1.0)


func _process(_delta: float) -> void:
	if modulate.a > 0.0:
		queue_redraw()


func _draw() -> void:
	var mid := size.x * 0.5
	HudDraw.text(self, Vector2(mid, 62), _title, 64, _tone, 0)
	var half := 210.0 * _open
	for s in [-1.0, 1.0]:
		draw_polygon(PackedVector2Array([Vector2(mid, 78), Vector2(mid + s * half, 78), Vector2(mid + s * half, 80), Vector2(mid, 80)]),
				PackedColorArray([_tone, Color(_tone, 0), Color(_tone, 0), _tone]))
	if _sub != "":
		HudDraw.text(self, Vector2(mid, 106), _sub, 18, Color(HudDraw.BONE, _open), 0, HudDraw.BODY)
