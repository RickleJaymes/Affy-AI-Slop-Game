## Friends: who is there and how they are doing. Before anybody came it shows the join code, and
## while the player is down, how long friends have left to help.
extends Control

const ROW := 30.0
const WIDTH := 190.0


func _process(_delta: float) -> void:
	visible = Net.active
	if visible:
		position = Vector2(30.0, get_viewport_rect().size.y - 124.0)
		queue_redraw()


## Stacked on top of the own health.
func _draw() -> void:
	var mates := get_tree().get_nodes_in_group("teammate")
	var alone := not Net.guest and Net.roster.size() == 1
	var y := -ROW * mates.size() - (60.0 if alone else 0.0)
	if alone:
		HudDraw.plate(self, Rect2(0, y, WIDTH, 50), Color(HudDraw.PLATE, 0.5), 8.0, HudDraw.AMBER)
		HudDraw.text(self, Vector2(12, y + 18), "JOIN CODE FOR FRIENDS", 13, HudDraw.MUTED)
		HudDraw.text(self, Vector2(12, y + 42), Net.code if Net.code != "" else "...", 24, HudDraw.AMBER)
		y += 60.0
	for mate: Teammate in mates:
		var color := Net.color_of(mate.peer)
		HudDraw.plate(self, Rect2(0, y, WIDTH, ROW - 4), Color(HudDraw.PLATE, 0.45), 6.0, color)
		var room := WIDTH - 24.0
		if mate.downed:
			var note := "DOWN %d" % ceili(mate.bleeding) if mate.bleeding > 0.0 else "OUT"
			HudDraw.text(self, Vector2(WIDTH - 10, y + 17), note, 15, HudDraw.RED, 1)
			room -= 62.0
		else:
			HudDraw.bar(self, Rect2(10, y + ROW - 11, WIDTH - 24, 4), mate.health.health / mate.health.max_health, color, 0.0, 1, 2.0)
		HudDraw.text_fit(self, Vector2(12, y + 16), Net.name_of(mate.peer), 15, room, HudDraw.BONE)
		if mate.doing() != "":
			HudDraw.text(self, Vector2(WIDTH + 10, y + 17), mate.doing().to_upper(), 15, color)
		y += ROW
	_draw_down()


func _draw_down() -> void:
	var line := Net.crew.lifeline
	if not is_instance_valid(line) or not line.is_down() or not GameState.running:
		return
	var view := get_viewport_rect().size
	var at := Vector2(view.x * 0.5, view.y * 0.66) - global_position
	HudDraw.plate(self, Rect2(at.x - 230, at.y - 44, 460, 84), Color(0.08, 0.01, 0.01, 0.72), 10.0)
	if line.is_out():
		HudDraw.text(self, at + Vector2(0, -8), "OUT UNTIL THE NIGHT IS OVER", 26, HudDraw.RED, 0)
		HudDraw.text(self, at + Vector2(0, 20), "You come back in the morning if somebody makes it", 16, HudDraw.BONE, 0, HudDraw.BODY)
		return
	HudDraw.text(self, at + Vector2(0, -8), "YOU ARE DOWN   %d" % ceili(line.left), 28, HudDraw.RED, 0)
	HudDraw.text(self, at + Vector2(0, 14), "A friend can help you up: stand next to you and hold %s" % Controls.key_name(&"interact"), 16, HudDraw.BONE, 0, HudDraw.BODY)
	HudDraw.bar(self, Rect2(at.x - 200, at.y + 24, 400, 6), line.left / Lifeline.BLEED, HudDraw.RED, 0.0, 1, 3.0)
