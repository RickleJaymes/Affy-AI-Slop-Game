## The world goes dark and comes back.
class_name Blackout
extends CanvasLayer


func run(seconds: float) -> void:
	layer = 3
	var rect := ColorRect.new()
	rect.color = Color(0, 0, 0, 0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(rect)
	var tw := create_tween()
	tw.tween_property(rect, "color:a", 1.0, 2.2)
	tw.tween_interval(maxf(seconds - 4.4, 0.0))
	tw.tween_property(rect, "color:a", 0.0, 2.2)
	tw.tween_callback(queue_free)
