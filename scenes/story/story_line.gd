## The campaign: one step after the other, from Main Street to the top of the wall. Something without a face
## has a lot to say about it, pages lie about, gates open, six pieces of a way over come together. With
## friends, the host decides when a step is done and everybody goes through the same motions (see NetPlot).
## What the town does by itself from day to day is in OddTown.
class_name StoryLine
extends Node3D

signal chapter_started(chapter: ChapterData)
signal chapter_done(chapter: ChapterData)
signal page_found(note: NoteData)

const COLOR := Color(0.93, 0.62, 0.3)
const RADIO := preload("res://resources/story/radio.tres")
const FOREMAN := preload("res://resources/zombies/foreman.tres")
const DONE_SOUND := preload("res://assets/audio/generated/craft_done.wav")
const PAGE_SOUND := preload("res://assets/audio/generated/note.wav")
const PUT_SOUND := preload("res://assets/audio/generated/item_drop.wav")
const START_SOUND := preload("res://assets/audio/generated/engine_start.wav")
const HOLD_REACH := 15.0
const PAGE_XP := 40
const MOST_ANSWERS := 3           ## friends who have something to say to one step
const POST_AT := 85.0             ## those who stand about at a place are there once somebody comes this near
const GATE_NOISE := 60.0
const PARTS := 6
const RUNS := [ChapterData.Kind.HOLD, ChapterData.Kind.BUILD]      ## goes on for a while, loudly
const KNOCK := 1.7                ## seconds between two blows of the hammer
const TOWER_NOISE := 55.0
const WALKED_OFF := 14.0         ## metres from where they woke up

var chapters := ChapterData.all()
## Index of the step in progress; chapters.size() when all are done.
var step := 0
var found := {}                   ## note id -> true
var given := {}                   ## item id -> what has been carried to the tower for this step
var choices := {}                 ## id of a CHOICE -> the answer that was given, 0 or 1
var radio := Radio.new()
var odd := OddTown.new()
## Off in tests, which want nobody to talk.
var automatic := true
## Nobody is there to close the pages.
var unattended := false

var _player: Player
var _spawner: WaveSpawner
var _manager: ZombieManager
var _way: Waypoint
var _spots: Array[Interactable] = []
var _held := -1.0                 # seconds the place has been held or kills made, below 0 = not started
var _hold_said := 0
var _posted := false              # the ones at the place are there
var _small_talk := 150.0          # seconds of silence before it has something to say
var _started := false
var _knock := 0.0
var _cried := false
var _was_bitten := false
var _talks := {}                  # topic -> how many of its lines have been said


func _ready() -> void:
	add_to_group("story")
	add_child(radio)
	odd.name = "OddTown"
	odd.story = self
	add_child(odd)
	_player = get_tree().get_first_node_in_group("player") as Player
	_spawner = get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner
	_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	for note in NoteData.all():
		_lay_out(note)
	RecipeData.learned = 0
	Events.day_started.connect(func(_day: int) -> void:
		_cried = false
		_whispers(&"mornings", 6.0))
	Events.night_started.connect(func(_day: int) -> void: _whispers(&"nights", 5.0))
	Events.pack_called.connect(func() -> void: _whispers(&"noise", 1.0))
	Events.item_crafted.connect(_on_crafted)
	Events.quiet_kill.connect(func() -> void:
		if current() and current().kind == ChapterData.Kind.QUIET:
			_did())
	Events.slept.connect(func() -> void:
		if current() and current().kind == ChapterData.Kind.REST and not Net.guest:
			finish())
	Events.player_health_changed.connect(func(now: float, most: float) -> void:
		if not _cried and now > 0.0 and now < most * 0.22:
			_cried = true
			_whispers(&"wounded", 1.0))
	(func() -> void:
		_player.wounds.changed.connect(func() -> void:
			if _player.wounds.stage() >= Wounds.Stage.BITTEN and not _was_bitten:
				_was_bitten = true
				_whispers(&"bitten", 4.0))).call_deferred()


func current() -> ChapterData:
	return chapters[step] if step < chapters.size() else null


## Share of the current task, below 0 if there is nothing to measure.
func fraction() -> float:
	var c := current()
	if c == null:
		return -1.0
	if c.kind == ChapterData.Kind.QUIET:
		return clampf(maxf(_held, 0.0) / c.count, 0.0, 1.0)
	return clampf(_held / c.hold_seconds, 0.0, 1.0) if c.kind in RUNS and _held >= 0.0 else -1.0


func hint() -> String:
	var c := current()
	if c == null:
		return ""
	if c.kind in RUNS and _held >= 0.0:
		return c.hold_hint if _near() else c.left_hint
	if c.kind == ChapterData.Kind.BUILD:
		return "%s\n%s" % [c.hint, "  ·  ".join(missing(true))]
	return c.hint


## What the tower still needs for this step, as "Wood 3/6".
func missing(all := false) -> Array[String]:
	var list: Array[String] = []
	var c := current()
	if c:
		for id: StringName in c.needs:
			if all or given.get(id, 0) < c.needs[id]:
				list.append("%s %d/%d" % [Items.get_item(id).display_name, mini(given.get(id, 0), c.needs[id]), c.needs[id]])
	return list


## What of the engine has been found so far.
func parts() -> Array[String]:
	var list: Array[String] = []
	for i in mini(step, chapters.size()):
		if chapters[i].part != "":
			list.append(chapters[i].part)
	return list


func _physics_process(delta: float) -> void:
	if not automatic or not GameState.running or _player.role.data == null:
		return
	if not _started:
		_started = true
		_begin(false)
	_think_aloud(delta)
	var c := current()
	if c == null:
		return
	if c.kind in RUNS and _held >= 0.0:
		_talk_while_holding(c)
		_go_up(c, delta)
	elif c.kind == ChapterData.Kind.LEAVE:
		_talk_on_the_way_up(c)
	if Net.guest:
		return
	_post_dead(c)
	match c.kind:
		ChapterData.Kind.READ:
			if found.has(c.note.id):
				finish()
		ChapterData.Kind.LOOK:
			_held = maxf(_held, 0.0) + delta
			var from := _place(c)
			if _held >= c.hold_seconds or (from and _held > 7.0 and _player.global_position.distance_to(from.global_position) > WALKED_OFF):
				finish()
		ChapterData.Kind.MAKE:
			if Party.standing(get_tree()).any(func(p: Player) -> bool: return not p is Teammate and c.items.any(func(i: StringName) -> bool: return p.inventory.count(i) > 0)):
				finish()
		ChapterData.Kind.HOLD, ChapterData.Kind.BUILD:
			if _held >= 0.0:
				if _near():
					_held += delta
				if _held >= c.hold_seconds:
					_spawner.end_siege()
					finish()


func _begin(quiet: bool) -> void:
	var c := current()
	if c == null:
		return
	_held = -1.0
	_posted = false
	chapter_started.emit(c)
	if not quiet:
		radio.say(c.calls, 1.0)
	odd.step_begun(c)
	if c.kind == ChapterData.Kind.LOOK:
		return
	var place := _place(c)
	if place == null:
		return
	var at := place.global_position
	_way = Waypoint.create(self, c.label, COLOR, at + Vector3.UP * (2.0 if c.kind == ChapterData.Kind.GATE else 0.7))
	match c.kind:
		ChapterData.Kind.TAKE:
			if c.id == &"crate":             # all around it, or the crate itself is in the way
				_offer(c.prompt, at + Vector3.UP * 0.55, 1.0, 0, Vector3(2.3, 1.7, 2.3))
			else:
				_offer(c.prompt, at + Vector3.UP * 0.1, 1.5, 0)
		ChapterData.Kind.HOLD:
			_offer(c.prompt, at + Vector3.UP * 1.1, 2.0, 0)
		ChapterData.Kind.BUILD:
			_offer(c.prompt, at + Vector3.UP * 0.9, 0.8, 0, Vector3(2.4, 1.8, 2.4))
		ChapterData.Kind.GATE:
			_offer(c.prompt, place.global_transform * Vector3(SectorMap.GATE_WIDTH * 0.5 + 0.05, 1.2, -0.75), 3.5, 0)
		ChapterData.Kind.LEAVE:
			_offer(c.prompt, at + Vector3.UP * 1.1, 1.0, 0, Vector3(3.0, 2.4, 2.4))
		ChapterData.Kind.CHOICE:
			var wide := Vector3(1.2, 1.8, 2.2) if c.id == &"drop" else Vector3(0.6, 0.7, 0.9)
			var up := Vector3.UP * (0.55 if c.id == &"drop" else 0.0)
			_offer(c.prompt, at + up + place.global_basis.x * -0.32, 2.5, 0, wide)
			_offer(c.prompt_2, at + up + place.global_basis.x * 0.32, 2.5, 1, wide)


func _place(c: ChapterData) -> Node3D:
	if c.place.begins_with("gate:"):
		for m: Node3D in get_tree().get_nodes_in_group("sector_gate"):
			if m.get_meta("index") == int(c.place.get_slice(":", 1)):
				return m
		return null
	return get_tree().get_first_node_in_group(c.place) as Node3D if c.place != "" else null


func _offer(prompt: String, at: Vector3, seconds: float, number: int, size := Vector3(0.9, 0.9, 0.9)) -> void:
	var spot := Interactable.create(size, at, prompt)
	spot.hold_time = seconds
	spot.around_solid = true
	spot.first = true
	spot.interacted.connect(func(_p: Player) -> void:
		var c := current()
		if c and c.kind == ChapterData.Kind.TAKE and c.note and not found.has(c.note.id):
			_open_note(c.note)                # it is in these hands
		_did(number))
	add_child(spot)
	_spots.append(spot)


## This player did what the step asks for.
func _did(number := 0) -> void:
	if current() and current().kind == ChapterData.Kind.BUILD:
		_bring()
		return
	if Net.guest:
		Net.plot.act_chapter(number)
	else:
		act(number)


## Out of the backpack, as much as is still needed.
func _bring() -> void:
	var c := current()
	var load_ := {}
	for id: StringName in c.needs:
		var amount := mini(c.needs[id] - given.get(id, 0), _player.inventory.count(id))
		if amount > 0:
			_player.inventory.take(id, amount)
			load_[id] = amount
	if load_.is_empty():
		Events.notice.emit("The tower still needs  " + "  ·  ".join(missing()), Events.NOTICE_WARN)
		return
	AudioManager.play_2d(PUT_SOUND, -4.0)
	if Net.guest:
		Net.plot.bring(load_)
	else:
		bring(load_)


## Host: somebody has put this down at the tower.
func bring(load_: Dictionary) -> void:
	var c := current()
	if c == null or c.kind != ChapterData.Kind.BUILD or _held >= 0.0:
		return
	for id: StringName in load_:
		if c.needs.has(id):
			given[id] = mini(given.get(id, 0) + int(load_[id]), c.needs[id])
	if not missing().is_empty():
		return
	_held = 0.0
	_hold_said = 0
	_drop_spots()
	_spawner.start_siege(3 + c.stage / 5)


## The tower grows while the work goes on, and everybody hears it.
func _go_up(c: ChapterData, delta: float) -> void:
	var tower := Tower.current(get_tree())
	if tower == null or c.stage == 0 or not _near():
		return
	_knock -= delta
	if _knock <= 0.0:
		_knock = KNOCK * randf_range(0.6, 1.3)
		tower.knock()
		if not Net.guest:
			_noise(TOWER_NOISE)
	var before := _stage_before(step)
	tower.set_built(before + int((c.stage - before) * clampf(_held / c.hold_seconds, 0.0, 1.0)), true)


## How much of the tower stood when this step began.
func _stage_before(at: int) -> int:
	var most := 0
	for i in mini(at, chapters.size()):
		most = maxi(most, chapters[i].stage)
	return most


func _talk_on_the_way_up(c: ChapterData) -> void:
	var share := _player.global_position.y / SectorMap.WALL_HEIGHT
	if _hold_said < c.hold_calls.size() and share > (_hold_said + 0.6) / c.hold_calls.size():
		radio.add(Radio.WHO, c.hold_calls[_hold_said])
		_hold_said += 1


## Host: somebody did what the step asks for. `number` is the answer they gave, where there is a choice.
func act(number := 0) -> void:
	var c := current()
	if c == null:
		return
	match c.kind:
		ChapterData.Kind.QUIET:
			_held = maxf(_held, 0.0) + 1.0
			if _held >= c.count:
				finish()
		ChapterData.Kind.HOLD:
			if _held >= 0.0:
				return
			_held = 0.0
			_hold_said = 0
			_drop_spots()
			_noise(70.0)
			_spawner.start_siege(5 if c.opens > 0 else 8)
		ChapterData.Kind.CHOICE:
			choices[c.id] = number
			_noise(c.loud if number == 0 else 0.0)
			finish()
		ChapterData.Kind.GATE:
			_noise(GATE_NOISE)
			_spawner.prowl(2 + step / 12, 6.0)
			finish()
		ChapterData.Kind.READ, ChapterData.Kind.REST, ChapterData.Kind.LOOK:
			pass
		_:
			_noise(c.loud)
			finish()


func _noise(radius: float) -> void:
	if _way and radius > 0.0:
		Events.noise_emitted.emit(_way.global_position, radius, self)


func _on_crafted(id: StringName) -> void:
	var c := current()
	if automatic and c and c.kind == ChapterData.Kind.MAKE and id in c.items:
		_did()


func held() -> float:
	return _held


## Guest: how far the host says they are.
func follow(p_held: float, p_step: int) -> void:
	if _started and p_step > step and GameState.running:      # missed something
		finish()
	var c := current()
	if c == null or not (c.kind in RUNS or c.kind == ChapterData.Kind.QUIET):
		return
	if c.kind in RUNS and p_held >= 0.0 and _held < 0.0:
		_hold_said = 0
		_drop_spots()
	_held = p_held


func _talk_while_holding(c: ChapterData) -> void:
	if _hold_said < c.hold_calls.size() and _held > (_hold_said + 0.3) * c.hold_seconds / c.hold_calls.size():
		radio.add(Radio.WHO, c.hold_calls[_hold_said])
		_hold_said += 1


func _near() -> bool:
	return _way != null and Party.anybody_near(get_tree(), _way.global_position, HOLD_REACH)


# ---------------------------------------------------------------- the dead at a place

## They are put there while nobody looks, most of them with their face to the wall.
func _post_dead(c: ChapterData) -> void:
	if _posted or _way == null or (c.sleepers == 0 and not c.guard):
		return
	var at := _way.global_position
	if not Party.anybody_near(get_tree(), at, POST_AT):
		return
	_posted = true
	for i in roundi(c.sleepers * (1.0 + 0.3 * (Net.headcount() - 1))):
		var spot := Vector3.INF
		for attempt in 12:
			var p := Ground.nearest(_manager.nav_map, at + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(4.0, 13.0))
			if absf(p.y - at.y) < 1.2 and Sectors.of(p) == Sectors.of(at) and SpawnScout.hidden(_player, p, 24.0):
				spot = p
				break
		if not spot.is_finite():
			continue
		var z := _spawner.raise(_spawner.config.pick(_spawner.strength(), _manager.count_of), spot)
		if z == null:
			continue
		if i % 3 == 2:
			z.beat = [spot, Ground.nearest(_manager.nav_map, spot + Vector3(7, 0, 2)), Ground.nearest(_manager.nav_map, spot + Vector3(1, 0, 8))]
		else:
			z.settle(Residents.to_the_wall(spot))
	if c.guard and not _manager.alive_zombies().any(func(o: Zombie) -> bool: return o.data.boss):
		var boss := _manager.spawn(FOREMAN, Ground.nearest(_manager.nav_map, at + Vector3(12, 0, 4)), false, _spawner.toughness())
		if boss:
			boss.pinned = true
			for i in 4:
				boss.beat.append(Ground.nearest(_manager.nav_map, at + Vector3(14, 0, 0).rotated(Vector3.UP, i * PI * 0.5)))


# ---------------------------------------------------------------- done

func finish() -> void:
	var c := current()
	Net.plot.chapter_done(step, choices)
	if Net.guest and c.kind == ChapterData.Kind.TAKE and c.note and not found.has(c.note.id):
		hear_of(c.note.id)
	_clear_place()
	var alt: bool = c.when != &"" and choices.get(c.when, 1) == 0
	hand_out(c.alt_reward if alt else c.reward)
	_player.role.add_xp(c.xp)
	AudioManager.play_2d(DONE_SOUND, -5.0)
	radio.say(c.alt_done if alt else c.done_calls, 1.2, c.caller)
	if c.part != "":
		Events.notice.emit("%s  ·  %d of %d for the way over" % [c.part, parts().size() + 1, PARTS], Events.NOTICE_ITEM)
	step += 1
	given = {}
	_hold_said = 0
	_apply_effects(true)
	if c.kind == ChapterData.Kind.LEAVE:
		_leave()
	if c.answers:
		_answer(c)
	chapter_done.emit(c)
	if c.kind != ChapterData.Kind.LEAVE:
		_begin(false)


## Into the backpack, or at the player's feet if it is full.
func hand_out(reward: Dictionary) -> void:
	for item: StringName in reward:
		var stack := Items.stack(item, reward[item])
		_player.pick_up(stack)
		if stack.count > 0:
			Net.loot.drop(stack, _player.global_position)


func _drop_spots() -> void:
	for s in _spots:
		if is_instance_valid(s):
			s.queue_free()
	_spots.clear()


func _clear_place() -> void:
	_drop_spots()
	if is_instance_valid(_way):
		_way.queue_free()
	_way = null
	_held = -1.0


func is_done(id: StringName) -> bool:
	for i in mini(step, chapters.size()):
		if chapters[i].id == id:
			return true
	return false


## Gates, lamps, and what people have learned to make: all of it follows from how far they are.
func _apply_effects(live: bool) -> void:
	var before := RecipeData.learned
	_player.boons.learn(RunBoons.due(step))
	RecipeData.learned = step
	if live:
		var names: Array[String] = []
		for r in Items.recipes:
			if r.chapter > before and r.chapter <= step:
				names.append(r.result.display_name)
		if not names.is_empty():
			Events.notice.emit("You know how to make: " + ", ".join(names), Events.NOTICE_ITEM)
	var open := 1
	for i in mini(step, chapters.size()):
		open = maxi(open, chapters[i].opens)
	var tower := Tower.current(get_tree())
	if tower:
		tower.set_built(_stage_before(step), live)
	var sectors := Sectors.current(get_tree())
	if sectors:
		sectors.open_up_to(open, live)
	if is_done(&"power"):
		for lights: StreetLights in get_tree().get_nodes_in_group("street_lights"):
			lights.restore_power()


## Up, and over. Those who aren't close by come along as well.
func _leave() -> void:
	if _player.vehicle:
		_player.vehicle.leave(true)
	_player.health.damage_scale = 0.0
	_player.menu_open = true
	AudioManager.play_2d(START_SOUND, 0.0)
	var dark := Blackout.new()
	add_child(dark)
	dark.run(60.0)
	GameState.running = false
	radio.hush()
	Records.set_flag("met_moist")
	Events.extracted.emit()


# ---------------------------------------------------------------- pages

func _lay_out(note: NoteData) -> void:
	var spot := get_tree().get_first_node_in_group(note.place_group()) as Node3D
	if spot == null:
		return
	Page.place(self, note, spot.global_transform).read.connect(_open_note.bind(note))


func _open_note(note: NoteData) -> void:
	if not found.has(note.id):
		found[note.id] = true
		_player.role.add_xp(PAGE_XP)
		Net.plot.page(note.id)
	AudioManager.play_2d(PAGE_SOUND, -6.0)
	page_found.emit(note)


## Somebody else read this one.
func hear_of(id: StringName, who := "Somebody") -> void:
	if found.has(id):
		return
	found[id] = true
	_player.role.add_xp(PAGE_XP)
	for note in NoteData.all():
		if note.id != id:
			continue
		AudioManager.play_2d(PAGE_SOUND, -10.0)
		Events.notice.emit("%s found \"%s\"  ·  %s to read it" % [who, note.title, Controls.key_name(&"journal")], Events.NOTICE_ITEM)


# ---------------------------------------------------------------- what is said

## The player's own word on it, and the friends' as well: in the same order on every computer.
func _answer(c: ChapterData) -> void:
	var key := StringName("%s_%d" % [c.id, choices.get(c.id, 1)]) if c.kind == ChapterData.Kind.CHOICE else c.id
	var people := {Net.my_id(): _player}
	people.merge(Net.crew.mates)
	var ids := people.keys()
	ids.sort()
	var said := {}
	for id: int in ids:
		if not is_instance_valid(people[id]) or people[id].role.data == null or said.has(people[id].role.data.id) or said.size() >= MOST_ANSWERS:
			continue
		said[people[id].role.data.id] = true
		radio.add_player(people[id].role, people[id].role.data.looks.words.replies.get(key, ""))


## When it is quiet, it talks.
func _think_aloud(delta: float) -> void:
	_small_talk -= delta
	if radio.is_talking():
		_small_talk = maxf(_small_talk, 70.0)
	if _small_talk <= 0.0 and not Net.guest:
		_small_talk = randf_range(190.0, 330.0)
		_whispers(&"quiet", 0.0)


## It has introduced itself.
func can_talk() -> bool:
	return is_done(&"drop")


## The next line on this, if there is one left: everybody hears the same one.
func _whispers(topic: StringName, after: float) -> void:
	if not automatic or Net.guest or not can_talk():
		return
	var lines: Array = RADIO.get(topic)
	var at: int = _talks.get(topic, 0)
	if at >= lines.size():
		if not topic in [&"wounded", &"noise"]:
			return
		at = 0
	_talks[topic] = at + 1
	radio.add(Radio.WHO, lines[at], null, after)
	Net.plot.chat(topic, at)


## [heading, text] for the end of a run that got out.
func epilogue() -> Array[String]:
	if step < chapters.size():
		return ["OVER", ""]
	var hand := "There was an arm over the edge, in a green sleeve. It had been there the whole time. You held out the card, and the fingers closed around it, and then around your wrist.\n\n\"Took you long enough,\" said Big Moist." if choices.get(&"tell", 1) == 1 \
			else "There was an arm over the edge, in a green sleeve. The hand was open, palm up. It was waiting for something, and you didn't have it anymore.\n\nIt took hold of you anyway."
	return ["OVER", hand + "\n\nYou looked. All of you looked.\n\nYou don't remember what you saw. You don't remember getting here. It's four o'clock, and you're standing on Main Street.\n\nDAY FORTY-EIGHT. GOOD LUCK."]


func save_state() -> Dictionary:
	return {"chapter": current().id if current() else &"", "found": found.keys(), "choices": choices, "given": given, "talks": _talks, "odd": odd.save_state()}


func load_state(s: Dictionary) -> void:
	step = _step_of(s.get("chapter", &"wake"))
	choices = s.get("choices", {}).duplicate()
	given = s.get("given", {}).duplicate()
	odd.load_state(s.get("odd", {}))
	_talks = s.get("talks", {})
	for id: StringName in s.get("found", []):
		found[id] = true
	_started = true
	_apply_effects(false)
	_begin(true)


func _step_of(id: StringName) -> int:
	for i in chapters.size():
		if chapters[i].id == id:
			return i
	return chapters.size() if id == &"" else 0
