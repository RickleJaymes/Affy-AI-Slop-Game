## Full map of the town (key M). The game keeps running while it is open.
class_name BigMap
extends Control

## Name -> where on the map (metres).
const PLACES := {
	"TOWN CENTRE": Vector2(0, -26), "TURRETS": Vector2(-52, 26), "GAS": Vector2(-24, 38), "FREIGHT": Vector2(38, 44), "CHAPEL": Vector2(-60, 46), "TRAILERS": Vector2(41, 92), "BARN": Vector2(-66, 92),
	"ELM STREET": Vector2(0, -52), "OAK AVENUE": Vector2(-60, -132), "LUMBER MILL": Vector2(102, -168), "RADIO MAST": Vector2(-168, -178), "SUBSTATION": Vector2(172, -98), "SWAMP": Vector2(-176, -54),
	"MOTEL": Vector2(-118, 4), "SCHOOL": Vector2(-42, 166), "CLINIC": Vector2(36, 164), "AIRSTRIP": Vector2(174, 28), "SCRAPYARD": Vector2(166, 172), "FARMLAND": Vector2(-170, 112), "WATER TOWER": Vector2(86, -72),
	"FORT MAYBE": Vector2(112, -46), "FLIGHT 9": Vector2(108, 46), "THE TRAIN": Vector2(8, -200), "HIGHWAY": Vector2(-3, 194), "FIRE STATION": Vector2(30, 106), "THE LODGE": Vector2(-116, -96),
	"CAMP": Vector2(-94, -34),
}
const WORLD := Town.GROUND
const IN_A_SENTENCE := {"TURRETS": "the turret shop", "GAS": "the gas station", "FREIGHT": "the freight yard", "TOWN CENTRE": "Main Street", "ELM STREET": "Elm Street", "OAK AVENUE": "Oak Avenue", "FORT MAYBE": "Fort Maybe", "FLIGHT 9": "the plane", "FARMLAND": "the fields", "THE LODGE": "the lodge", "THE TRAIN": "the train"}

var _player: Player


static func nearest_place(at: Vector3) -> String:
	var flat := Vector2(at.x, at.z)
	var best := ""
	for place: String in PLACES:
		if best == "" or PLACES[place].distance_to(flat) < PLACES[best].distance_to(flat):
			best = place
	return IN_A_SENTENCE.get(best, "the " + best.to_lower())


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
	for c: LootContainer in get_tree().get_nodes_in_group("marked_loot"):
		if not c.searched:
			HudDraw.gun_mark(self, _at(r, Vector2(c.global_position.x, c.global_position.z)), 8.0)
	for car: Vehicle in get_tree().get_nodes_in_group("vehicle"):
		if not car.wrecked and car != _player.vehicle:
			HudDraw.car_mark(self, _at(r, Vector2(car.global_position.x, car.global_position.z)), -car.global_rotation.y, 17.0, HudDraw.WATER)
	for w in Waypoint.all(get_tree()):
		var c := _at(r, Vector2(w.global_position.x, w.global_position.z))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -12), c + Vector2(10, 0), c + Vector2(0, 12), c + Vector2(-10, 0)]), Color(0, 0, 0, 0.7))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(7, 0), c + Vector2(0, 9), c + Vector2(-7, 0)]), w.color)
		HudDraw.text(self, c + Vector2(0, 28), w.label, 16, w.color, 0)
	for mate: Teammate in get_tree().get_nodes_in_group("teammate"):
		var m := _at(r, Vector2(mate.global_position.x, mate.global_position.z))
		HudDraw.mate_mark(self, m, -mate.camera_rig.yaw, 12.0, mate)
		var tag := Net.name_of(mate.peer) + ("  DOWN" if mate.downed else "")
		var wide := HudDraw.HEAD.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 14.0
		draw_rect(Rect2(m.x - wide * 0.5, m.y - 45, wide, 23), Color(0, 0, 0, 0.8))
		HudDraw.text(self, m + Vector2(0, -28), tag, 20, HudDraw.RED if mate.downed else Net.color_of(mate.peer), 0)
	var p := _at(r, Vector2(_player.global_position.x, _player.global_position.z))
	var arrow := PackedVector2Array()
	for v: Vector2 in [Vector2(0, -13), Vector2(8, 9), Vector2(0, 5), Vector2(-8, 9)]:
		arrow.append(p + v.rotated(-_player.camera_rig.yaw))
	draw_circle(p, 17.0 + sin(Time.get_ticks_msec() * 0.005) * 2.0, Color(HudDraw.AMBER, 0.22))
	draw_colored_polygon(arrow, HudDraw.AMBER)
	HudDraw.text(self, r.position + Vector2(side * 0.5, -20), "MAP", 24, HudDraw.AMBER, 0)
	HudDraw.car_mark(self, r.position + Vector2(side - 210, side - 20), PI * 0.5, 17.0, HudDraw.WATER)
	HudDraw.text(self, r.position + Vector2(side - 194, side - 14), "CAR THAT RUNS", 14, HudDraw.MUTED)
	HudDraw.key_cap(self, r.position + Vector2(side - 24, side - 32), Controls.key_name(&"map"), 24)


func _at(r: Rect2, world: Vector2) -> Vector2:
	return r.position + (world / WORLD + Vector2(0.5, 0.5)) * r.size
