## Under the minimap: how far away rescue is, the story so far, and the side jobs on offer.
extends Control

var _spawner: WaveSpawner
var _board: JobBoard
var _way_out: Extraction
var _story: StoryLine
var _fresh := {}               # job -> seconds since it appeared


func _process(delta: float) -> void:
	if _spawner == null:
		_spawner = get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner
		_board = get_tree().get_first_node_in_group("job_board") as JobBoard
		_story = get_tree().get_first_node_in_group("story") as StoryLine
		_way_out = get_tree().get_first_node_in_group("extraction") as Extraction
		return
	if _board:
		for job in _board.active:
			_fresh[job] = _fresh.get(job, 0.0) + delta
	queue_redraw()


func _draw() -> void:
	if _spawner == null or _way_out == null:
		return
	var y := _draw_main()
	y = _draw_story(y)
	y = _draw_favours(y)
	for job in _board.active:
		y = _draw_job(job, y)
	_draw_goal(y)


func _draw_main() -> float:
	var goal := _spawner.config.last_wave
	var tone := HudDraw.AMBER
	var title := ""
	var text := ""
	var value := -1.0
	match _way_out.state:
		Extraction.State.CLOSED:
			var fighting := _spawner.phase in [WaveSpawner.Phase.SPAWNING, WaveSpawner.Phase.CLEARING]
			var nights := maxi(_spawner.wave - int(fighting), 0)
			title = "SURVIVE %d NIGHTS" % goal
			text = "%d behind you" % nights if nights > 0 else "Then a helicopter can get you out"
			value = clampf(float(nights) / maxi(goal, 1), 0.0, 1.0)
			if nights >= goal:
				title = "STILL HERE"
				text = "One more night, then call again"
		Extraction.State.OPEN:
			tone = Extraction.COLOR
			title = "GET OUT"
			text = "Call the helicopter at the landing zone"
		Extraction.State.CALLED:
			tone = HudDraw.RED
			title = "HOLD OUT   %s" % HudDraw.clock(_way_out.time_left)
			text = "The helicopter is on its way"
			value = 1.0 - _way_out.time_left / Extraction.WAIT
		Extraction.State.LANDED:
			tone = Extraction.COLOR
			title = "GET ON BOARD"
			text = "Now!"
		_:
			return 0.0
	HudDraw.plate(self, Rect2(0, 0, size.x, 62 if value >= 0.0 else 54), Color(HudDraw.PLATE, 0.68), 8, tone)
	HudDraw.text(self, Vector2(14, 23), title, 18, tone)
	HudDraw.text(self, Vector2(14, 43), text, 14, Color(HudDraw.BONE, 0.85), -1, HudDraw.BODY)
	if value >= 0.0:
		HudDraw.bar(self, Rect2(14, 51, size.x - 30, 5), value, tone, 0.0, goal if _way_out.state == Extraction.State.CLOSED else 1, 3.0)
	return 72.0


func _draw_story(y: float) -> float:
	var c := _story.current() if _story else null
	if c == null or (c.kind == ChapterData.Kind.LEAVE and _way_out.state != Extraction.State.CLOSED):
		return y
	var f := _story.fraction()
	var h := 52.0 if f < 0.0 else 58.0
	HudDraw.plate(self, Rect2(0, y, size.x, h), Color(HudDraw.PLATE, 0.68), 8, StoryLine.COLOR)
	HudDraw.text(self, Vector2(14, y + 21), c.title.to_upper(), 16, StoryLine.COLOR)
	HudDraw.text(self, Vector2(14, y + 40), _story.hint(), 14, Color(HudDraw.BONE, 0.85), -1, HudDraw.BODY)
	if f >= 0.0:
		HudDraw.bar(self, Rect2(14, y + 47, size.x - 30, 4), f, StoryLine.COLOR, 0.0, 1, 3.0)
	return y + h + 8.0


## What people in town are waiting for: one line each, three at most.
func _draw_favours(y: float) -> float:
	if _story == null:
		return y
	var open := _story.favours.open()
	for f: FavourData in open.slice(0, 3):
		HudDraw.plate(self, Rect2(0, y, size.x, 26), Color(HudDraw.PLATE, 0.6), 6, Favours.COLOR)
		HudDraw.text_fit(self, Vector2(14, y + 18), _story.favours.hint(f), 14, size.x - 24, Color(HudDraw.BONE, 0.85), HudDraw.BODY)
		y += 31.0
	return y + (4.0 if not open.is_empty() else 0.0)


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


func _draw_job(job: Job, y: float) -> float:
	var age: float = _fresh.get(job, 0.0)
	var slide := pow(clampf(1.0 - age * 2.0, 0.0, 1.0), 3.0) * 120.0
	var a := clampf(age * 3.0, 0.0, 1.0)
	var f := job.shown_share()
	var h := 52.0 if f < 0.0 else 58.0
	HudDraw.plate(self, Rect2(slide, y, size.x, h), Color(HudDraw.PLATE, 0.68 * a), 8, Color(Job.COLOR, a))
	HudDraw.text(self, Vector2(slide + 14, y + 21), job.title.to_upper(), 16, Color(Job.COLOR, a))
	HudDraw.text(self, Vector2(slide + size.x - 12, y + 21), job.shown_text(), 15, Color(HudDraw.BONE, a), 1)
	HudDraw.text(self, Vector2(slide + 14, y + 40), job.hint, 14, Color(HudDraw.BONE, 0.8 * a), -1, HudDraw.BODY)
	if f >= 0.0:
		HudDraw.bar(self, Rect2(slide + 14, y + 47, size.x - 30, 4), f, Color(Job.COLOR, a), 0.0, 1, 3.0)
	return y + h + 8.0
