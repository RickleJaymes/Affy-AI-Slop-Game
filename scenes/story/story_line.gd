## The story: one chapter after the other, told by pages in the town and a voice on the radio.
## It runs beside the nights; nobody has to follow it, but it says why you are here.
class_name StoryLine
extends Node3D

signal chapter_started(chapter: ChapterData)
signal chapter_done(chapter: ChapterData)
signal page_found(note: NoteData)

const COLOR := Color(0.95, 0.52, 0.36)
const RADIO := preload("res://resources/story/radio.tres")
const DONE_SOUND := preload("res://assets/audio/generated/craft_done.wav")
const PAGE_SOUND := preload("res://assets/audio/generated/note.wav")
const TAPE_SOUND := preload("res://assets/audio/generated/tape.wav")
const HOLD_REACH := 15.0
const PAGE_XP := 40
const MOST_ANSWERS := 3           ## friends who have something to say to one chapter
const FOREMAN_DELAY := 14.0       ## time to hear the radio and reload
const FORMER: Array[StringName] = [&"message", &"shift", &"grove", &"children", &"foreman", &"case", &"valve", &"out"]
const WEAKER := 0.85              ## horde health once the valve is shut

var chapters := ChapterData.all()
## Index of the chapter in progress; chapters.size() when all are done.
var step := 0
var found := {}                   ## note id -> true
var foreman_dead := false
var radio := Radio.new()
var favours := Favours.new()
## Off in tests, which want the radio to be quiet.
var automatic := true:
	set(on):
		automatic = on
		if favours:
			favours.active = on
## Nobody is there to close the pages.
var unattended := false

var _player: Player
var _spawner: WaveSpawner
var _manager: ZombieManager
var _way: Waypoint
var _spot: Interactable
var _run: Callable                # what it does
var _case: Node3D
var _foreman: Zombie
var _foreman_in := 0.0           # seconds until he sets out
var _held := -1.0                 # seconds the place has been held, below 0 = not started
var _next_guests := 0.0
var _hold_said := 0
var _small_talk := 150.0          # seconds of silence before Wren thinks aloud
var _started := false
var _cried := false
var _thought := randi() % 6


func _ready() -> void:
	add_to_group("story")
	add_child(radio)
	favours.story = self
	favours.active = automatic
	add_child(favours)
	_player = get_tree().get_first_node_in_group("player") as Player
	_spawner = get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner
	_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	for note in NoteData.all():
		if note.id != &"mill" and note.needs == &"":        # June's letter turns up with the case
			_lay_out(note)
	Events.day_started.connect(_on_day)
	Events.night_started.connect(func(day: int) -> void: _chat("nights", RADIO.nights, day - 1, 5.0))
	Events.extracted.connect(_on_extracted)
	(func() -> void:
		var way_out := get_tree().get_first_node_in_group("extraction") as Extraction
		if way_out:
			way_out.landed.connect(func() -> void:
				if is_done(&"wren"):
					_chat("landed", RADIO.landed, 0, 1.0))).call_deferred()
	Events.zombie_killed.connect(func(data: ZombieData, _head: bool, _at: Vector3) -> void:
		if data.boss:
			foreman_dead = true)
	Events.player_health_changed.connect(func(now: float, most: float) -> void:
		if not _cried and now > 0.0 and now < most * 0.22:
			_cried = true
			var which := randi() % RADIO.wounded.size()
			_chat("wounded", RADIO.wounded, which, 1.0)
			if automatic:
				Net.plot.chat(&"wounded", which))


func current() -> ChapterData:
	return chapters[step] if step < chapters.size() else null


## Share of the current task, below 0 if there is nothing to measure.
func fraction() -> float:
	return clampf(_held / current().hold_seconds, 0.0, 1.0) if current() and current().kind == ChapterData.Kind.HOLD and _held >= 0.0 else -1.0


func hint() -> String:
	var c := current()
	if c == null:
		return ""
	if c.kind == ChapterData.Kind.HOLD and _held >= 0.0:
		return c.hold_hint if _near() else c.left_hint
	return c.hint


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
	if Net.guest:
		_go_along(delta)
		return
	match c.kind:
		ChapterData.Kind.READ:
			if found.has(c.note.id):
				finish()
		ChapterData.Kind.BOSS:
			if foreman_dead:
				finish()
			else:
				_call_foreman(delta)
		ChapterData.Kind.HOLD:
			_hold(delta)


func _begin(quiet: bool) -> void:
	var c := current()
	if c == null:
		return
	_foreman_in = FOREMAN_DELAY
	chapter_started.emit(c)
	if not quiet:
		radio.say(c.id + "_start", c.calls, 9.0 if step == 0 else 1.0)
		if c.answer_first:
			_answer(c)
	var place := get_tree().get_first_node_in_group(c.place) as Node3D if c.place != "" else null
	if place == null:
		return
	_way = Waypoint.create(self, c.label, COLOR, place.global_position + Vector3.UP * 0.7)
	match c.kind:
		ChapterData.Kind.TAKE:
			_lay_out(c.note)
			_case = _make_case(place.global_transform)
			_offer(c, place.global_position + place.global_basis.x * 0.5 + Vector3.UP * 0.2, func() -> void:
				if not found.has(c.note.id):
					_open_note(c.note)
				_visit(6)
				finish())
		ChapterData.Kind.HOLD:
			_held = -1.0
			_offer(c, place.global_position + Vector3.UP * 1.1, func() -> void:
				_held = 0.0
				_hold_said = 0
				_next_guests = 1.0
				_spot.queue_free()
				Events.noise_emitted.emit(place.global_position, 70.0, self))


func _offer(c: ChapterData, at: Vector3, run: Callable) -> void:
	_spot = Interactable.create(Vector3(0.9, 0.9, 0.9), at, c.prompt)
	_spot.hold_time = 1.5
	_spot.around_solid = true
	_run = run
	_spot.interacted.connect(func(_p: Player) -> void:
		if Net.guest:
			if c.kind == ChapterData.Kind.TAKE:
				_open_note(c.note)             # it is in these hands, the host's take it from there
			Net.plot.act_chapter()
		else:
			run.call())
	add_child(_spot)


# ---------------------------------------------------------------- with friends, see NetPlot

## Host: a guest did what the chapter asks for.
func act() -> void:
	if is_instance_valid(_spot) and not _spot.is_queued_for_deletion():
		_run.call()


func held() -> float:
	return _held


## Guest: how long the host says the place has been held.
func follow(p_held: float, p_step: int) -> void:
	if _started and p_step > step and GameState.running:      # missed something
		finish()
	if current() == null or current().kind != ChapterData.Kind.HOLD:
		return
	if p_held >= 0.0 and _held < 0.0:
		_hold_said = 0
		if is_instance_valid(_spot):
			_spot.queue_free()
	_held = p_held


## Guest: the same calls and marks as at the host's, who decides when it is over.
func _go_along(_delta: float) -> void:
	var c := current()
	if c.kind == ChapterData.Kind.HOLD and _held >= 0.0:
		_talk_while_holding(c)
	elif c.kind == ChapterData.Kind.BOSS and not foreman_dead:
		if not (is_instance_valid(_foreman) and _foreman.is_alive() and _foreman.data.boss):
			_foreman = null
			for z in _manager.alive_zombies():
				if z.data.boss:
					_foreman = z
		if _foreman:
			_mark_foreman()


## Somebody else read this one.
func hear_of(id: StringName, who := "Somebody") -> void:
	if found.has(id):
		return
	found[id] = true
	_player.role.add_xp(PAGE_XP)
	for note in NoteData.all():
		if note.id != id:
			continue
		if note.tape:
			_play_tape(note)
			Events.notice.emit("%s found June's tape \"%s\"" % [who, note.title], Events.NOTICE_ITEM)
		else:
			AudioManager.play_2d(PAGE_SOUND, -10.0)
			Events.notice.emit("%s found \"%s\"  ·  %s to read it" % [who, note.title, Controls.key_name(&"journal")], Events.NOTICE_ITEM)


## Water runs out while everything within earshot comes to see.
func _hold(delta: float) -> void:
	if _held < 0.0:
		return
	if _near():
		_held += delta
		_talk_while_holding(current())
	_next_guests -= delta
	if _next_guests <= 0.0:
		_next_guests = 6.5
		_visit(3 + GameState.wave / 3)
	if _held >= current().hold_seconds:
		finish()


func _talk_while_holding(c: ChapterData) -> void:
	if _hold_said < c.hold_calls.size() and _held > (_hold_said + 0.3) * c.hold_seconds / c.hold_calls.size():
		radio.say_one(c.id + "_hold", c.hold_calls, _hold_said)
		_hold_said += 1


func _near() -> bool:
	return _way != null and Party.anybody_near(get_tree(), _way.global_position, HOLD_REACH)


func _visit(count: int) -> void:
	if Net.guest:
		return
	_spawner.send(count, maxi(GameState.wave, 2), _spawner.config.health_multiplier(maxi(GameState.wave, 1)) * _spawner.weakness)


## He comes when the story gets to him, whatever night it is, and comes back if he ever gets lost.
func _call_foreman(delta: float) -> void:
	if is_instance_valid(_foreman) and _foreman.is_alive() and _foreman.data.boss:
		_mark_foreman()
		return
	_foreman_in -= delta
	if _foreman_in <= 0.0:
		_foreman_in = 10.0
		_foreman = _spawner.send_boss()


func _mark_foreman() -> void:
	if _way == null:
		_way = Waypoint.create(self, "THE FOREMAN", COLOR, _foreman.global_position)
	_way.position = _foreman.global_position + Vector3.UP * 2.6


func finish() -> void:
	var c := current()
	Net.plot.chapter_done(step)
	if Net.guest and c.kind == ChapterData.Kind.TAKE and not found.has(c.note.id):
		hear_of(c.note.id)
	_clear_place()
	hand_out(c.reward)
	_player.role.add_xp(c.xp)
	AudioManager.play_2d(DONE_SOUND, -5.0)
	radio.say(c.id + "_done", c.done_calls, 1.2)
	if not c.answer_first:
		_answer(c)
	step += 1
	_apply_effects()
	_lay_out_late(c.id)
	chapter_done.emit(c)
	_begin(false)


## Into the backpack, or at the player's feet if it is full.
func hand_out(reward: Dictionary) -> void:
	for item: StringName in reward:
		var stack := Items.stack(item, reward[item])
		AmmoLuck.fit(stack, _player, 1.0)
		_player.pick_up(stack)
		if stack.count > 0:
			Net.loot.drop(stack, _player.global_position)


## Something made a noise: `count` of them come to see.
func invite(count: int) -> void:
	_visit(count)


func _clear_place() -> void:
	for n: Variant in [_way, _spot, _case]:
		if is_instance_valid(n):
			n.queue_free()
	_way = null
	_spot = null
	_case = null
	_held = -1.0


func is_done(id: StringName) -> bool:
	for i in mini(step, chapters.size()):
		if chapters[i].id == id:
			return true
	return false


func _apply_effects() -> void:
	_spawner.weakness = WEAKER if is_done(&"valve") else 1.0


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
	if note.tape:
		_play_tape(note)
		Events.notice.emit("June's tape \"%s\", kept in the journal" % note.title, Events.NOTICE_ITEM)
		return
	AudioManager.play_2d(PAGE_SOUND, -6.0)
	page_found.emit(note)


## June's voice, while you walk on. The words are kept in the journal as well.
func _play_tape(note: NoteData) -> void:
	AudioManager.play_2d(TAPE_SOUND, -8.0)
	for line in note.spoken_lines():
		radio.add("June  (tape)", line, VoiceSet.recording(&"june", line), 0.8)


## Pages that only turn up once a chapter is done.
func _lay_out_late(chapter: StringName) -> void:
	for note in NoteData.all():
		if note.needs == chapter:
			_lay_out(note)


# ---------------------------------------------------------------- radio, ending

## The player's own word on it, and the friends' as well: in the same order on every computer.
func _answer(c: ChapterData) -> void:
	var people := {Net.my_id(): _player}
	people.merge(Net.crew.mates)
	var ids := people.keys()
	ids.sort()
	var said := {}
	for id: int in ids:
		if not is_instance_valid(people[id]) or people[id].role.data == null or said.has(people[id].role.data.id) or said.size() >= MOST_ANSWERS:
			continue
		said[people[id].role.data.id] = true
		radio.add_player(people[id].role, people[id].role.data.looks.words.replies.get(c.id, ""))


## Wren is alone up there. On a quiet day she talks, until the story makes her stop.
func _think_aloud(delta: float) -> void:
	_small_talk -= delta
	if radio.is_talking():
		_small_talk = maxf(_small_talk, 60.0)
	if _small_talk <= 0.0 and not Net.guest:
		_small_talk = randf_range(200.0, 320.0)
		if current() == null or current().id != &"dispatch":
			_chat("quiet", RADIO.quiet, _thought % RADIO.quiet.size(), 0.0)
			if automatic:
				Net.plot.chat(&"quiet", _thought % RADIO.quiet.size())
			_thought += 1



func _on_day(day: int) -> void:
	_cried = false
	_chat("mornings", RADIO.mornings, day - 1, 6.0)


func _chat(name: String, lines: Array[String], index: int, after: float) -> void:
	if automatic:
		radio.say_one(name, lines, index, after)


func _on_extracted() -> void:
	radio.hush()
	if current() and current().kind == ChapterData.Kind.LEAVE:
		_clear_place()
		step += 1


## [heading, text] for the end of a run that got out: the town, then everybody who came along.
func epilogue() -> Array[String]:
	var ending := _town_ending()
	var friends := favours.endings()
	if not friends.is_empty():
		ending[1] += "\n\n" + "\n".join(friends)
	if friends.size() == FavourData.ORDER.size() and step >= chapters.size():
		ending[0] = "EVERYBODY GOT OUT"
	return ending


func _town_ending() -> Array[String]:
	if step >= chapters.size():
		return ["THE CASE IS OUT", "Four months later the first shots are handed out in a school gym. The label says HALE-1.\nNineteen children are first in line. Number twenty is a dispatcher with black fingernails, and she cries the whole time."]
	if is_done(&"wren"):
		return ["YOU GOT HER OUT", "Wren sat by the window and named every street she could see. The case was on her knees."]
	if is_done(&"valve"):
		return ["YOU GOT IT OUT", "The case reaches the lab, and nobody drops a match on Brannock. The voice on the radio stayed behind.\nYou could hear her until the hills got in the way."]
	if is_done(&"case"):
		return ["YOU GOT IT OUT", "The case reaches the lab. The water in Brannock still runs, and it runs downhill.\nIt will do. It has to."]
	if step > 0:
		return ["YOU MADE IT OUT", "You know a little of what happened here, and nobody believes that little.\nJune's work is still lying in the mill."]
	return ["YOU MADE IT OUT", "You never found out what happened to June.\nSome nights the radio clicks, as if somebody wants to say something."]


## A steel case with a red cross and a lamp that is still green.
func _make_case(at: Transform3D) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_transform = at.translated_local(Vector3(0.5, 0.0, 0.0))
	for part: Array in [[Vector3(0.44, 0.2, 0.3), Vector3(0, 0.1, 0), Color(0.55, 0.58, 0.6), 0.0], [Vector3(0.45, 0.02, 0.31), Vector3(0, 0.12, 0), Color(0.2, 0.21, 0.22), 0.0],
			[Vector3(0.14, 0.012, 0.045), Vector3(0, 0.2, 0), Color(0.7, 0.08, 0.05), 0.0], [Vector3(0.045, 0.012, 0.14), Vector3(0, 0.2, 0), Color(0.7, 0.08, 0.05), 0.0],
			[Vector3(0.03, 0.02, 0.03), Vector3(0.17, 0.2, 0.1), Color(0.2, 1.0, 0.4), 1.5]]:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		var m := StandardMaterial3D.new()
		m.albedo_color = part[2]
		m.metallic = 0.5 if part[3] == 0.0 else 0.0
		m.roughness = 0.45
		if part[3] > 0.0:
			m.emission_enabled = true
			m.emission = part[2] * part[3]
		box.material = m
		mi.mesh = box
		mi.position = part[1]
		n.add_child(mi)
	return n


func save_state() -> Dictionary:
	return {"chapter": current().id if current() else &"", "favours": favours.save_state(), "found": found.keys(), "foreman": foreman_dead}


func load_state(s: Dictionary) -> void:
	step = _step_of(s)
	for id: StringName in s.get("found", []):
		found[id] = true
	foreman_dead = s.get("foreman", false)
	favours.load_state(s.get("favours", {}))
	for i in step:
		_lay_out_late(chapters[i].id)
	_started = true
	_apply_effects()
	_begin(true)


## Saves from before 1.6 counted eight chapters.
func _step_of(s: Dictionary) -> int:
	var id: StringName = s.get("chapter", &"")
	if s.has("step"):
		id = FORMER[s.step] if s.step < FORMER.size() else &""
	elif not s.has("chapter"):
		return 0
	for i in chapters.size():
		if chapters[i].id == id:
			return i
	return chapters.size()
