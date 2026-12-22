## Full map of the town (key M). The game keeps running while it is open.
extends Control

## Name -> where on the map (metres).
const PLACES := {
	"HARDWARE": Vector2(-46, -25), "GROCERY": Vector2(-21, -4), "DINER": Vector2(15, -4), "PHARMACY": Vector2(33, -26), "SHERIFF": Vector2(56, -4), "GAS": Vector2(-26, 33),
	"FREIGHT": Vector2(38, 29), "CHAPEL": Vector2(-60, 44), "BARN": Vector2(-70, 88), "FARM": Vector2(-42, 92), "TRAILERS": Vector2(41, 66), "CABIN": Vector2(50, -84), "OLD CABIN": Vector2(-56, -86),
	"WATER TOWER": Vector2(86, -76), "ROADBLOCK": Vector2(95, 10), "CAMP": Vector2(-94, -34), "ELM STREET": Vector2(0, -50),
}
const WORLD := 260.0

var _player: Player


func _ready() -> void:
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE


func toggle() -> void:
	visible = not visible


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map") and GameState.running:
		toggle()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("pause"):
		visible = false
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if visible:
		if _player == null:
			_player = get_tree().get_first_node_in_group("player") as Player
		queue_redraw()


func _draw() -> void:
	if _player == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.012, 0.015, 0.55))
	var side := minf(size.x, size.y) * 0.86
	var r := Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side))
	draw_rect(r.grow(10), Color(0.03, 0.035, 0.04, 0.95))
	draw_texture_rect(Minimap.MAP, r, false, Color(1.45, 1.42, 1.35))
	draw_rect(r.grow(10), Color(HudDraw.AMBER, 0.6), false, 2.0)
	for i in range(1, 6):
		var o := side * i / 6.0
		draw_line(r.position + Vector2(o, 0), r.position + Vector2(o, side), Color(1, 1, 1, 0.05))
		draw_line(r.position + Vector2(0, o), r.position + Vector2(side, o), Color(1, 1, 1, 0.05))
	for label: String in PLACES:
		HudDraw.text(self, _at(r, PLACES[label]) + Vector2(0, 5), label, 15, HudDraw.BONE, 0)
	var p := _at(r, Vector2(_player.global_position.x, _player.global_position.z))
	var arrow := PackedVector2Array()
	for v: Vector2 in [Vector2(0, -13), Vector2(8, 9), Vector2(0, 5), Vector2(-8, 9)]:
		arrow.append(p + v.rotated(-_player.camera_rig.yaw))
	draw_circle(p, 17.0 + sin(Time.get_ticks_msec() * 0.005) * 2.0, Color(HudDraw.AMBER, 0.22))
	draw_colored_polygon(arrow, HudDraw.AMBER)
	HudDraw.text(self, r.position + Vector2(side * 0.5, -20), "MAP", 24, HudDraw.AMBER, 0)
	HudDraw.key_cap(self, r.position + Vector2(side - 24, side - 32), Controls.key_name(&"map"), 24)


func _at(r: Rect2, world: Vector2) -> Vector2:
	return r.position + (world / WORLD + Vector2(0.5, 0.5)) * r.size
