## Big centred announcements: nightfall, dawn, the next part of town. They slide open, hold and fade.
extends Control

var _title := ""
var _sub := ""
var _tone := HudDraw.BONE
var _open := 0.0
var _tween: Tween


func _ready() -> void:
	modulate.a = 0.0
	Events.special_met.connect(func(data: ZombieData) -> void: announce(data.tip.get_slice(":", 0), data.tip.get_slice(":", 1).strip_edges(), Color(1.0, 0.62, 0.25)))
	Events.boss_appeared.connect(func(z: Zombie) -> void: announce(z.data.display_name.to_upper(), "He ran the mill. He never went home.", HudDraw.RED))
	Events.night_started.connect(func(day: int) -> void: announce("NIGHT %s" % HudDraw.number_word(day).to_upper(), "It does not get dark.", HudDraw.RED))
	Events.day_started.connect(func(day: int) -> void: announce("DAY %s" % HudDraw.number_word(day).to_upper(), "It's four o'clock.", HudDraw.AMBER))
	Events.marked_day.connect(func() -> void: announce("THEY KNOW", "Until tomorrow, all of them know where you are.", HudDraw.RED))
	Events.wave_started.connect(func(wave: int, _count: int) -> void:
		if not _has_clock():
			announce("WAVE %d" % wave, "", HudDraw.RED))
	Events.wave_cleared.connect(func(wave: int) -> void:
		if not _has_clock():
			announce("WAVE %d CLEARED" % wave, "", HudDraw.AMBER)
)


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
