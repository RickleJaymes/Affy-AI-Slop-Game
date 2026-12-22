## Top-center wave readout: countdown between waves, zombies left, and a fading announcement.
extends VBoxContainer

@onready var title: Label = $Title
@onready var detail: Label = $Detail
@onready var banner: Label = $Banner

var _spawner: WaveSpawner
var _tween: Tween


func _ready() -> void:
	banner.modulate.a = 0.0
	Events.wave_started.connect(func(wave: int, _count: int) -> void: _announce("WAVE %d" % wave))
	Events.wave_cleared.connect(func(wave: int) -> void: _announce("WAVE %d CLEARED" % wave))


func _process(_delta: float) -> void:
	if _spawner == null:
		_spawner = get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner
	visible = _spawner != null and _spawner.phase != WaveSpawner.Phase.STOPPED
	if not visible:
		return
	if _spawner.phase == WaveSpawner.Phase.RESTING:
		title.text = "WAVE %d IN %d" % [_spawner.wave + 1, ceili(_spawner.timer)]
	else:
		title.text = "WAVE %d  ·  %d LEFT" % [_spawner.wave, _spawner.remaining()]
	detail.text = "%d kills" % GameState.kills


func _announce(text: String) -> void:
	banner.text = text
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(banner, "modulate:a", 1.0, 0.3)
	_tween.tween_interval(1.8)
	_tween.tween_property(banner, "modulate:a", 0.0, 0.8)
