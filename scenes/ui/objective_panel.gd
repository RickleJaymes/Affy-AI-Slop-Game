## Top left, always there: what to do next, how much of the way over has been found, and what the player saves up for.
extends Control

var _spawner: WaveSpawner
var _story: StoryLine


func _process(delta: float) -> void:
	if _spawner == null:
		_spawner = get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner
		_story = get_tree().get_first_node_in_group("story") as StoryLine
		return
	queue_redraw()


func _draw() -> void:
	if _spawner == null:
		return
	_draw_small(_draw_goal(_draw_parts(_draw_story(0.0))))


## How high the tower is, out of the wall. Shown once people know about it.
func _draw_parts(y: float) -> float:
	if _story == null or not _story.is_done(&"save"):
		return y
	var tower := Tower.current(get_tree())
	if tower == null:
		return y
	var high := tower.height()
	HudDraw.plate(self, Rect2(0, y, size.x, 46), Color(HudDraw.PLATE, 0.6), 8, HudDraw.GOLD)
	HudDraw.text(self, Vector2(14, y + 19), "THE WAY OVER", 14, HudDraw.GOLD)
	HudDraw.text(self, Vector2(size.x - 12, y + 19), "%d / %d m" % [high, SectorMap.WALL_HEIGHT], 14, HudDraw.BONE, 1)
	var wide := (size.x - 28.0 - 5.0 * (SectorMap.STAGES - 1)) / SectorMap.STAGES
	for i in SectorMap.STAGES:
		var at := Rect2(14 + i * (wide + 5.0), y + 28, wide, 8)
		draw_rect(at, Color(HudDraw.BONE, 0.16))
		at.size.x *= clampf(high / SectorMap.STAGE_HEIGHT - i, 0.0, 1.0)
		draw_rect(at, HudDraw.GOLD)
	return y + 54.0


func _draw_story(y: float) -> float:
	var c := _story.current() if _story else null
	if c == null:
		return y
	var f := _story.fraction()
	var words := size.x - 32.0
	var hint := _story.hint()
	var tall := HudDraw.BODY.get_multiline_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, words, 19).y
	var way := _way()
	var h := 40.0 + tall + (30.0 if way else 6.0) + (0.0 if f < 0.0 else 12.0)
	HudDraw.plate(self, Rect2(0, y, size.x, h), Color(HudDraw.PLATE, 0.78), 8, StoryLine.COLOR)
	HudDraw.text(self, Vector2(16, y + 23), "OBJECTIVE", 15, StoryLine.COLOR)
	HudDraw.text(self, Vector2(size.x - 14, y + 23), "%d / %d" % [_story.step + 1, _story.chapters.size()], 14, HudDraw.MUTED, 1)
	HudDraw.paragraph(self, Vector2(16, y + 31), hint, words, 19, HudDraw.BONE)
	if way:
		_draw_way(Vector2(16, y + 40 + tall), way)
	if f >= 0.0:
		HudDraw.bar(self, Rect2(16, y + h - 12, size.x - 34, 6), f, StoryLine.COLOR, 0.0, 1, 3.0)
	return y + h + 8.0


func _way() -> Waypoint:
	for w in Waypoint.all(get_tree()):
		if w.get_parent() == _story:
			return w
	return null


## Which way, and how far.
func _draw_way(at: Vector2, way: Waypoint) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	var to := way.global_position - player.global_position
	var turn := atan2(to.x, -to.z) + player.camera_rig.yaw
	var c := at + Vector2(9, 9)
	var tip := Vector2.UP.rotated(turn)
	var side := tip.orthogonal()
	draw_colored_polygon(PackedVector2Array([c + tip * 9.0, c - tip * 7.0 + side * 6.5, c - tip * 3.0, c - tip * 7.0 - side * 6.5]), StoryLine.COLOR)
	HudDraw.text(self, at + Vector2(28, 15), "%s  ·  %d m" % [way.label, roundi(to.length())], 16, StoryLine.COLOR)


## What the player is saving up for (chosen in the crafting menu).
## Three small things to do besides.
func _draw_small(y: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.goals.open.is_empty():
		return
	var open := player.goals.open
	HudDraw.plate(self, Rect2(0, y, size.x, 14 + 25 * open.size()), Color(HudDraw.PLATE, 0.6), 8, HudDraw.BONE)
	for i in open.size():
		var g := open[i]
		var line := y + 24 + 25 * i
		HudDraw.text_fit(self, Vector2(14, line), SmallGoals.text(g), 16, size.x - 84, Color(HudDraw.BONE, 0.9), HudDraw.BODY)
		HudDraw.text(self, Vector2(size.x - 14, line), "%d / %d" % [g.have, g.need], 15, HudDraw.GOLD if g.have > 0 else HudDraw.MUTED, 1)


## Returns where the next one goes.
func _draw_goal(y: float) -> float:
	var player := get_tree().get_first_node_in_group("player") as Player
	var goal := player.crafter.goal if player else null
	if goal == null:
		return y
	var ready_now := goal.can_craft(player.inventory)
	var tone := HudDraw.GREEN if ready_now else HudDraw.GOLD
	HudDraw.plate(self, Rect2(0, y, size.x, 52), Color(HudDraw.PLATE, 0.68), 8, tone)
	ItemIcon.paint(self, goal.result, Rect2(size.x - 40, y + 2, 32, 26), 0.9)
	HudDraw.text_fit(self, Vector2(14, y + 21), goal.result.display_name.to_upper(), 16, size.x - 60, tone)
	var needs: Array[String] = []
	for id: StringName in goal.ingredients:
		needs.append("%s %d/%d" % [Items.get_item(id).display_name, mini(player.inventory.count(id), goal.ingredients[id]), goal.ingredients[id]])
	HudDraw.text_fit(self, Vector2(14, y + 40), "Ready to craft" if ready_now else "  ·  ".join(needs), 14, size.x - 24, Color(HudDraw.BONE, 0.85), HudDraw.BODY)
	return y + 60.0
