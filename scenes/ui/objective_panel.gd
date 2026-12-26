## Under the minimap: what to do next, how much of the way over has been found, and what the player saves up for.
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
	_draw_goal(_draw_parts(_draw_story(0.0)))


## Six boxes: what is still missing to get over the wall. Shown once people know about it.
func _draw_parts(y: float) -> float:
	if _story == null or not _story.is_done(&"save"):
		return y
	var have := _story.parts()
	HudDraw.plate(self, Rect2(0, y, size.x, 46), Color(HudDraw.PLATE, 0.6), 8, HudDraw.GOLD)
	HudDraw.text(self, Vector2(14, y + 19), "THE WAY OVER", 14, HudDraw.GOLD)
	HudDraw.text(self, Vector2(size.x - 12, y + 19), "%d / %d" % [have.size(), StoryLine.PARTS], 14, HudDraw.BONE, 1)
	var wide := (size.x - 28.0 - 5.0 * (StoryLine.PARTS - 1)) / StoryLine.PARTS
	for i in StoryLine.PARTS:
		draw_rect(Rect2(14 + i * (wide + 5.0), y + 28, wide, 8), HudDraw.GOLD if i < have.size() else Color(HudDraw.BONE, 0.16))
	return y + 54.0


func _draw_story(y: float) -> float:
	var c := _story.current() if _story else null
	if c == null:
		return y
	var f := _story.fraction()
	var tall := HudDraw.BODY.get_multiline_string_size(_story.hint(), HORIZONTAL_ALIGNMENT_LEFT, size.x - 24.0, 14).y
	var h := 34.0 + tall + (0.0 if f < 0.0 else 8.0)
	HudDraw.plate(self, Rect2(0, y, size.x, h), Color(HudDraw.PLATE, 0.68), 8, StoryLine.COLOR)
	HudDraw.text(self, Vector2(14, y + 21), c.title.to_upper(), 16, StoryLine.COLOR)
	HudDraw.paragraph(self, Vector2(14, y + 27), _story.hint(), size.x - 24.0, 14, Color(HudDraw.BONE, 0.85))
	if f >= 0.0:
		HudDraw.bar(self, Rect2(14, y + h - 9, size.x - 30, 4), f, StoryLine.COLOR, 0.0, 1, 3.0)
	return y + h + 8.0


## What the player is saving up for (chosen in the crafting menu).
func _draw_goal(y: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	var goal := player.crafter.goal if player else null
	if goal == null:
		return
	var ready_now := goal.can_craft(player.inventory)
	var tone := HudDraw.GREEN if ready_now else HudDraw.GOLD
	HudDraw.plate(self, Rect2(0, y, size.x, 52), Color(HudDraw.PLATE, 0.68), 8, tone)
	ItemIcon.paint(self, goal.result, Rect2(size.x - 40, y + 2, 32, 26), 0.9)
	HudDraw.text_fit(self, Vector2(14, y + 21), goal.result.display_name.to_upper(), 16, size.x - 60, tone)
	var needs: Array[String] = []
	for id: StringName in goal.ingredients:
		needs.append("%s %d/%d" % [Items.get_item(id).display_name, mini(player.inventory.count(id), goal.ingredients[id]), goal.ingredients[id]])
	HudDraw.text_fit(self, Vector2(14, y + 40), "Ready to craft" if ready_now else "  ·  ".join(needs), 14, size.x - 24, Color(HudDraw.BONE, 0.85), HudDraw.BODY)
