## Short messages at the right edge ("+30 Rifle Ammo"). Newest at the bottom, fading out.
extends VBoxContainer

const MAX_LINES := 6


func _ready() -> void:
	Events.notice.connect(_add)


func _add(text: String, color: Color) -> void:
	# Repeating the same warning restarts it instead of stacking copies.
	if get_child_count() > 0:
		var last := get_child(-1) as Label
		if last.text == text and color == Events.NOTICE_WARN:
			last.free()
	while get_child_count() >= MAX_LINES:
		get_child(0).free()
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	add_child(label)
	var tw := label.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(label, "modulate:a", 0.0, 0.7)
	tw.tween_callback(label.queue_free)
