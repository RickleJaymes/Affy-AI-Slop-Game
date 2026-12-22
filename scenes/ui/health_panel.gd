## Bottom-left health bar plus the red screen-edge flash when hurt or badly wounded.
extends Control

@onready var bar: ProgressBar = $Bar
@onready var number: Label = $Number
@onready var vignette: ColorRect = $"../Vignette"

var _flash := 0.0
var _low := 0.0


func _ready() -> void:
	Events.player_health_changed.connect(_on_health_changed)
	Events.player_damaged.connect(func(info: DamageInfo) -> void:
		_flash = minf(_flash + 0.35 + info.amount / 60.0, 1.0))


func _process(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 1.6)
	var pulse := _low * (0.45 + 0.15 * sin(Time.get_ticks_msec() * 0.005))
	var strength := maxf(_flash, pulse)
	vignette.visible = strength > 0.01
	(vignette.material as ShaderMaterial).set_shader_parameter("strength", strength)


func _on_health_changed(current: float, maximum: float) -> void:
	bar.max_value = maximum
	bar.value = current
	number.text = str(ceili(current))
	_low = clampf(1.0 - current / (maximum * 0.35), 0.0, 1.0)
