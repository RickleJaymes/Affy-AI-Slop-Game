## Automated test of townspeople, turret shop, side jobs, skipping the wait and the way out.
## Run: godot --headless --fixed-fps 60 --path . -- --story-test[=people|jobs|cafe|bbq|escape|tale|favours|voices]
extends "res://tools/test_base.gd"

const WALKER := preload("res://resources/zombies/walker.tres")

var _manager: ZombieManager
var _spawner: WaveSpawner
var _clock: DayNight
var _board: JobBoard
var _said: Array[String] = []


func _run() -> void:
	seed(77)
	_manager = get_parent().get_node("Zombies")
	_spawner = get_parent().get_node("WaveSpawner")
	_board = get_parent().get_node("Jobs")
	_board.automatic = false
	_clock = get_parent().clock
	_clock.running = false
	_player.health.invulnerable = true
	Events.spoken.connect(func(who: String, line: String, _s: float) -> void: _said.append(who + ": " + line))
	while not _manager.is_ready_to_spawn():
		await get_tree().physics_frame
	await _wait(0.5)
	if argument in ["", "people"]:
		await _test_people()
		await _test_shop()
		await _test_shoulder()
	if argument in ["", "jobs"]:
		await _test_jobs()
		await _test_long_jobs()
	if argument in ["", "cafe"]:
		await _test_cafe()
	if argument in ["", "bbq"]:
		await _test_bbq()
	if argument in ["", "tale"]:
		await _test_tale()
	if argument in ["", "favours"]:
		await _test_favours()
	if argument in ["", "voices"]:
		await _test_words()
		await _test_banter()
	if argument in ["", "escape"]:
		await _test_skip()
		await _test_escape()


func _go(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await _wait(0.2)


func _npc(id: StringName) -> Npc:
	for n: Npc in get_tree().get_nodes_in_group("npc"):
		if n.data.id == id:
			return n
	return null


## Walks up to somebody and presses the real key.
func _talk(n: Npc) -> void:
	await _go(NavigationServer3D.map_get_closest_point(_manager.nav_map, n.global_position + n.global_basis * Vector3(0, 0, -1.9)) + Vector3.UP * 0.05)
	await _aim_at(n.global_position + Vector3.UP * 1.3, 20)
	for i in 12:          # the camera needs a moment to catch up after the jump
		if _player.interactor.focused and _player.interactor.focused.prompt.begins_with("Talk"):
			break
		await _wait(0.25)
		await _aim_at(n.global_position + Vector3.UP * 1.3, 20)
	await _tap("interact")
	await _wait(0.3)


## The bunny cafe: her line, a coffee with the key, rabbits that stay in, cameras that watch.
func _test_cafe() -> void:
	var cafe := get_parent().find_children("*", "BunnyCafe", true, false).front() as BunnyCafe
	var her := _npc(&"bunny")
	_check(cafe != null and her != null, "the Big Bunny Bar is open")
	_said.clear()
	await _talk(her)
	_check(_said == ["Big Bunny Bar: Make sure you get your bunny rabbits and flock cameras installed"] and her.data.voice != null, "she says her line %s" % [_said])
	_check(cafe.bunnies.size() == BunnyCafe.COUNT, "rabbits all over the floor (%d)" % cafe.bunnies.size())
	var room := get_tree().get_first_node_in_group("cafe_room") as Node3D
	var before := cafe.bunnies.map(func(b: Bunny) -> Vector3: return b.global_position)
	var worst := 0.0
	for i in 40:                  # walks about among them, which makes them run
		if i % 5 == 0:
			await _go((cafe.bunnies[randi() % cafe.bunnies.size()] as Bunny).global_position + Vector3.UP * 0.05)
		await _wait(0.3)
		for b in cafe.bunnies:
			var at := room.to_local(b.global_position)
			worst = maxf(worst, maxf(maxf(absf(at.x) - b.room.size.x * 0.5, absf(at.z) - b.room.size.y * 0.5), absf(at.y) - 0.14))
	_check(worst <= 0.01, "none of them leaves the room or the floor (%.2f)" % worst)
	var moved := range(before.size()).filter(func(i: int) -> bool: return cafe.bunnies[i].global_position.distance_to(before[i]) > 0.3).size()
	_check(moved >= 7, "and they hop about (%d moved)" % moved)
	await _go(room.global_position)
	await _wait(1.0)
	_check_cameras(room.global_position, 16, 10)
	_player.needs.water = 40.0
	_player.stats.stamina = 5.0
	var items := _player.inventory.slots.map(func(s: ItemStack) -> int: return s.count if s else 0)
	_check(await _stand_at(cafe.coffee), "the coffee machine can be reached")
	await _tap("interact")
	await _wait(1.0)
	_check(_player.item_use.is_active() and cafe.coffee.prompt == "Coffee is brewing", "a cup is poured")
	await _wait(1.6)
	_check(_player.needs.water > 55.0 and _player.stats.stamina > 90.0, "coffee helps (water %.0f, stamina %.0f)" % [_player.needs.water, _player.stats.stamina])
	_check(items == _player.inventory.slots.map(func(s: ItemStack) -> int: return s.count if s else 0), "and costs nothing from the backpack")
	await _tap("interact")
	await _wait(0.3)
	_check(not _player.item_use.is_active(), "the next cup takes a moment")
	await _wait(BunnyCafe.BREW)
	_check(cafe.coffee.prompt == "Drink a coffee", "and then it's ready")
	await _test_jukeboxes()


## Three machines, a song each. Sound runs in real time, however fast the test does.
func _test_jukeboxes() -> void:
	var all := get_tree().get_nodes_in_group(Jukebox.GROUP)
	var titles := all.map(func(j: Jukebox) -> String: return j.title)
	_check(titles.size() == 3 and "BBB" in titles and "WHER TF IS MY BBB" in titles and "AFFA" in titles, "three jukeboxes with a song each %s" % [titles])
	var one: Jukebox = all[titles.find("BBB")]
	var two: Jukebox = all[titles.find("WHER TF IS MY BBB")]
	var affa: Jukebox = all[titles.find("AFFA")]
	var tunes := get_tree().get_nodes_in_group(Jukebox.TUNES)
	var quiet := func(p: AudioStreamPlayer3D) -> bool: return p.stream_paused
	var sounds := get_parent().find_children("*", "Soundscape", true, false).front() as Soundscape
	_check(all.all(func(j: Jukebox) -> bool: return not j.is_playing() and not (j._voice.stream as AudioStreamMP3).loop), "all are quiet until somebody asks")
	_check(await _stand_at(one.spot), "the first one can be reached")
	await _tap("interact")
	await _wait(0.2)
	_check(one.is_playing() and one.spot.prompt == "Now playing: BBB" and tunes.size() >= 4 and tunes.all(quiet), "the key starts its song and every radio in town goes quiet")
	_check(await _stand_at(two.spot), "the other one can be reached")
	await _tap("interact")
	await _wait(0.2)
	_check(two.queued and not two.is_playing() and one.is_playing(), "its song waits for its turn")
	await _go(Vector3(0, 0.05, -100))
	await _wait(2.0)
	_check(one.is_playing() and one._voice is AudioStreamPlayer and maxf(sounds._calm.volume_db, sounds._fight.volume_db) <= Soundscape.SILENT, "it replaces the game's music, on the other side of town too")
	_check(await _plays_out(one), "the first song plays to its end")
	_check(two.is_playing() and not two.queued and one.spot.prompt == "Play \"BBB\"", "then the second one starts")
	_check(await _plays_out(two) and not one.is_playing(), "plays to its end, and that's that")
	await _wait(2.0)
	_check(not tunes.any(quiet) and maxf(sounds._calm.volume_db, sounds._fight.volume_db) > -12.0, "the game's music and the radios are back")
	var affy: Npc = get_tree().get_nodes_in_group("npc").filter(func(n: Npc) -> bool: return n.data.id == &"affy")[0]
	_check(affy.global_position.distance_to(affa.global_position) < 3.0, "Affy has one next to him (%.1f m)" % affy.global_position.distance_to(affa.global_position))
	_check(await _stand_at(affa.spot), "it can be reached")
	await _tap("interact")
	await _wait(0.4)
	_check(affa.is_playing() and affa.spot.prompt == "Now playing: AFFA", "and plays his song")
	_check(await _plays_out(affa) and not Jukebox.is_on(get_tree()), "to its end")


## Skips to the last moments of a song and waits for it to stop by itself.
func _plays_out(box: Jukebox) -> bool:
	box._voice.seek(box._voice.stream.get_length() - 0.4)
	var until := Time.get_ticks_msec() + 4000
	while box.is_playing() and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	await _wait(0.1)
	return not box.is_playing()


## The cameras of one shop: how many there are, and how many have the player in sight.
func _check_cameras(shop: Vector3, count: int, watching: int) -> void:
	var all := get_parent().find_children("*", "SecurityCameras", true, false).front() as SecurityCameras
	var cams := all.cameras.filter(func(c: WatchCamera) -> bool: return c.global_position.distance_to(shop) < 11.5)
	var on_player := cams.filter(func(c: WatchCamera) -> bool: return (-c._head.global_basis.z).angle_to(_player.global_position + Vector3.UP * 1.5 - c._head.global_position) < 0.2).size()
	_check(cams.size() == count and on_player >= watching, "%d cameras, %d on the player" % [cams.size(), on_player])


## TDOGS BBQ: his line, a wall-to-wall view of the customer, and a plate with the key.
func _test_bbq() -> void:
	var him := _npc(&"tdog")
	_check(him != null, "TDOGS BBQ is open")
	_said.clear()
	await _talk(him)
	_check(_said == ["TDOG: I GOT BEANS, GREENS, POTATO, TOMATO"] and him.data.voice != null, "he says his line %s" % [_said])
	await _wait(1.0)
	_check_cameras(him.global_position, 22, 14)
	_player.needs.food = 20.0
	_player.health.health = 50.0
	var items := _player.inventory.slots.map(func(s: ItemStack) -> int: return s.count if s else 0)
	var plate := (get_parent().find_children("*", "Serving", true, false).filter(func(s: Serving) -> bool: return s._item.id == &"bbq_plate").front() as Serving).spot
	_check(await _stand_at(plate), "the plates can be reached")
	await _tap("interact")
	await _wait(1.0)
	_check(_player.item_use.is_active() and plate.prompt == "The next plate is on the grill", "a plate is served")
	await _wait(2.2)
	_check(_player.needs.food > 70.0 and _player.health.health > 65.0, "it fills you up (food %.0f, health %.0f)" % [_player.needs.food, _player.health.health])
	_check(items == _player.inventory.slots.map(func(s: ItemStack) -> int: return s.count if s else 0), "and costs nothing from the backpack")


func _test_people() -> void:
	var affy := _npc(&"affy")
	var bd := _npc(&"bd")
	var man := _npc(&"old_man")
	var moist := _npc(&"moist")
	_check(affy != null and bd != null and man != null and moist != null, "Affy, BD, This Old Man and Big Moist are in town")
	_said.clear()
	await _talk(moist)
	_check(_said == ["BIG MOIST: GAMES OVER, I QUIT, I AM AFK"] and moist.data.voice != null, "Big Moist quits %s" % [_said])
	_said.clear()
	await _talk(affy)
	_check(_said == ["Affy: I KNOW WHATS WRONG WITH IT, IT AINT GOT NO GAS IN IT"], "Affy says his line first %s" % [_said])
	var heard := {}
	for t in 5:
		_said.clear()
		await _talk(affy)
		_check(_said.size() == 1 and _said[0].trim_prefix("Affy: ") in affy.data.words.lines[&"talk"], "then he runs his mouth %s" % [_said])
		heard[_said[0]] = true
	_check(heard.size() == 5, "without saying the same thing twice")
	_said.clear()
	await _talk(bd)
	_check(_said == ["BD: ..."] and bd.data.voice == null, "BD doesn't answer %s" % [_said])
	await _wait(1.0)
	var to := (_player.global_position - bd.global_position) * Vector3(1, 0, 1)
	_check((-bd._model.global_basis.z).angle_to(to.normalized()) < 0.35 and bd._model.watching, "BD stares at the player")
	_said.clear()
	await _talk(man)
	_check(_said.size() == 1 and _said[0].to_lower().begins_with("this old man: have you met my wife"), "This Old Man introduces his wife %s" % [_said])
	_check(man._model.pointing and man.point_target.distance_to(man.global_position) < 5.0, "and points at the turret")
	var z := _manager.spawn(WALKER, man.global_position + Vector3(0, 0, 1.0), false)
	await _wait(0.5)
	_check(z.is_alive() and is_instance_valid(man), "zombies leave townspeople alone")
	_manager.despawn_all()


## Plays the whole story through, page by page.
func _test_tale() -> void:
	var story := get_parent().story as StoryLine
	var journal := get_parent().get_node("Journal") as Journal
	_player.role.choose(CharacterData.all()[0])
	var pages := get_tree().get_nodes_in_group("page")
	_check(pages.size() == NoteData.ORDER.size() - 2, "every page and tape lies somewhere, two of them turn up later (%d)" % pages.size())
	for p: Page in pages:
		var near := NavigationServer3D.map_get_closest_point(_manager.nav_map, p.global_position)
		_check(near.distance_to(p.global_position) < 2.3, "'%s' can be reached (%.1f m from where you can stand)" % [p.data.title, near.distance_to(p.global_position)])
	for note in NoteData.all():
		if note.tape:
			_check(note.spoken_lines().all(func(s: String) -> bool: return VoiceSet.recording(&"june", s) != null), "June recorded '%s'" % note.title)
	for c in story.chapters:
		for name: StringName in c.reward:
			_check(Items.has(name), "chapter reward %s exists" % name)
		_check(c.place == "" or get_tree().get_first_node_in_group(c.place) != null, "chapter '%s' has its place" % c.title)
	_check(story.chapters.all(func(c: ChapterData) -> bool: return not (c.calls + c.done_calls).is_empty()) \
			and StoryLine.RADIO.mornings.size() > 5 and not StoryLine.RADIO.wounded.is_empty(), "the radio has its lines")
	story.automatic = true
	await _wait(0.2)
	_check(story.current().id == &"message" and Waypoint.all(get_tree()).any(func(w: Waypoint) -> bool: return w.label == "JUNE'S CLINIC"), "the story starts at the clinic")
	for i in 6:
		var c := story.current()
		await _read(c.note, pages)
		_check(journal.is_open() and get_tree().paused, "reading '%s' opens it" % c.note.title)
		journal.close()
		await _wait(0.2)
		_check(story.step == i + 1, "chapter %d is done" % (i + 1))
	await _wait(12.0)
	_check(story.radio.said > 0 and _said.any(func(s: String) -> bool: return s.begins_with(Radio.WHO)), "Wren calls on the radio")
	_check(story.current().kind == ChapterData.Kind.BOSS, "now it is the Foreman's turn")
	_spawner.stop()
	_check(not _manager.alive_zombies().any(func(z: Zombie) -> bool: return z.data.boss), "he isn't there before")
	var away := [0.0]
	Events.boss_appeared.connect(func(z: Zombie) -> void: away[0] = z.distance_to_player(), CONNECT_ONE_SHOT)
	await _wait(StoryLine.FOREMAN_DELAY)
	var boss := story._foreman
	_check(boss != null and boss.data.boss and away[0] >= 45.0, "he sets out for you from afar, on day %d (%.0f m)" % [_clock.day, away[0]])
	_check(Waypoint.all(get_tree()).any(func(w: Waypoint) -> bool: return w.label == "THE FOREMAN"), "and the compass shows where he is")
	boss.release()
	await _wait(11.0)
	_check(story._foreman and story._foreman.is_alive() and story._foreman.data.boss, "if he gets lost he comes again")
	_kill(story._foreman)
	await _wait(0.3)
	_check(_said.any(func(s: String) -> bool: return s.begins_with(_player.role.data.display_name)), "and the player answers her")
	_check(story.current().id == &"case", "his key opens the saw room")
	_check(await _stand_at(story._spot), "the case can be reached")
	await _hold_key(story._spot)
	await _wait(0.2)
	_check(story.found.has(&"mill") and story.current().id == &"valve", "June's letter and the case")
	journal.close()
	_manager.despawn_all()
	_check(await _stand_at(story._spot), "the valve can be reached")
	await _hold_key(story._spot)
	await _wait(20.0)
	_check(_manager.alive_count >= 6 and story.fraction() > 0.35, "the valve draws them in (%d, %d%%)" % [_manager.alive_count, story.fraction() * 100])
	await _wait(27.0)
	_check(story.is_done(&"valve") and _spawner.weakness < 1.0, "with the water off the horde gets weaker")
	_manager.despawn_all()
	_check(story.epilogue()[0] == "YOU GOT IT OUT", "leaving now would leave Wren behind")
	_check(story.current().id == &"dispatch" and get_tree().get_nodes_in_group("page").any(func(p: Page) -> bool: return p.data.id == &"tape_6"), "June's last tape turns up, and Wren goes quiet")
	await _read(story.current().note, get_tree().get_nodes_in_group("page"))
	journal.close()
	await _wait(0.2)
	_check(story.current().id == &"wren" and await _stand_at(story._spot), "Wren's door can be reached")
	await _hold_key(story._spot)
	story.radio.hush()                   # what the hurry of this test has piled up
	_said.clear()
	await _wait(20.0)
	_check(_manager.alive_count >= 6 and story.fraction() > 0.35 and story.hint() == story.current().hold_hint, "the noise draws them in (%d, %d%%)" % [_manager.alive_count, story.fraction() * 100])
	await _wait(21.0)
	_check(story.is_done(&"wren") and _said.has(Radio.WHO + ": " + story.chapters[10].hold_calls[2]), "the chain gives, and she has opinions about it")
	_manager.despawn_all()
	_check(story.epilogue()[0] == "YOU GOT HER OUT", "she will be on board")
	var saved: Dictionary = bytes_to_var(var_to_bytes(story.save_state()))
	story.step = 0
	story.found.clear()
	story._clear_place()
	story.load_state(saved)
	_check(story.current().id == &"out" and story.found.size() == 8, "the story is saved (%s, %d pages)" % [story.current().id, story.found.size()])
	var old := {"step": 4, "found": [&"clinic"], "foreman": false}
	_check(story.chapters[story._step_of(old)].id == &"foreman" and story._step_of({"step": 8}) == 12 and story._step_of({}) == 0, "saves from before 1.6 still work")
	story._on_extracted()
	_check(story.current() == null and story.epilogue()[0] == "THE CASE IS OUT", "and it has an ending")
	story.automatic = false


## Goes there and presses the real key.
func _read(note: NoteData, pages: Array) -> void:
	var page: Page = pages.filter(func(p: Page) -> bool: return p.data == note)[0]
	await _go(NavigationServer3D.map_get_closest_point(_manager.nav_map, page.global_position) + Vector3.UP * 0.05)
	_check(_player.global_position.distance_to(page.global_position) < 2.4, "'%s' is within reach (%.1f m)" % [note.title, _player.global_position.distance_to(page.global_position)])
	for t in 12:
		await _aim_at(page.global_position + Vector3.UP * 0.1, 20)
		await _wait(0.1)
		if _player.interactor.focused and _player.interactor.focused.prompt.begins_with(page.verb()):
			break
	await _tap("interact")


## Everybody asks for something, gets it back, and turns up at the end with a gun.
func _test_favours() -> void:
	var story := get_parent().story as StoryLine
	var out := get_parent().get_node("Extraction") as Extraction
	_player.role.choose(CharacterData.all()[0])
	_spawner.stop()
	story.favours.active = true
	for f in story.favours.all:
		var n := _npc(f.id)
		n.talks = f.talks
		_said.clear()
		await _talk(n)
		_check(story.favours.step_of(f) == Favours.Step.LOOKING, "%s asks for %s" % [n.data.display_name, f.thing])
		await _wait(1.0)
		n._busy = 0.0
		await _wait(0.5)
		_check(_said.size() >= 2 or f.ask.size() == 1 and f.talks > 0, "in their own words %s" % [_said.slice(0, 2)])
		var it: Interactable = story.favours._things.get(f.id)
		_check(it != null and await _stand_at(it), "%s can be reached at %s" % [f.thing, f.label])
		await _hold_key(it)
		_check(story.favours.step_of(f) == Favours.Step.CARRYING, "and taken")
		_manager.despawn_all()
		n._busy = 0.0
		n._queue.clear()
		_said.clear()
		await _talk(n)
		_check(story.favours.step_of(f) == Favours.Step.DONE and _said.any(func(s: String) -> bool: return f.thanks[0] in s), "%s has it back %s" % [n.data.display_name, _said.slice(0, 2)])
	_check(story.favours.open().is_empty() and story.favours.endings().size() == 8, "all eight are happy")
	var saved: Dictionary = bytes_to_var(var_to_bytes(story.save_state()))
	story.favours.load_state({})
	story.load_state(saved)
	_check(story.favours.endings().size() == 8, "and that is saved")
	Events.wave_cleared.emit(10)
	await _stand_at(out._radio)
	await _hold_key(out._radio)
	_check(out.state == Extraction.State.CALLED, "the helicopter is called")
	await _wait(63.0)
	var allies := story.favours.allies
	_check(allies.size() == 8, "everybody turns up (%d)" % allies.size())
	var off := allies.map(func(a: Ally) -> float: return Vector2(a.global_position.x - out.pad().x, a.global_position.z - out.pad().z).length())
	_check(off.min() > 5.5 and off.max() < 14.0, "around the landing zone (%.1f to %.1f m)" % [off.min(), off.max()])
	_check(allies.all(func(a: Ally) -> bool: return absf(a.global_position.y) < 0.5 and a._model._gun != null), "on their feet, armed")
	_manager.despawn_all()
	_spawner.stop()
	_player.global_position = out.pad() + Vector3(0, 0.1, 40)
	var z := _manager.spawn(WALKER, out.pad() + Vector3(0, 0, -16), false)
	for i in 60:
		if not z.is_alive():
			break
		await _wait(0.1)
	_check(not z.is_alive(), "and they shoot")
	out.time_left = 1.0
	await _wait(8.0)
	out.stay()
	await _wait(0.2)
	_check(story.favours.allies.is_empty() and out.state != Extraction.State.CALLED, "they go home if you stay")


## Every character has something to say about everything, and everything is recorded.
func _test_words() -> void:
	for c in CharacterData.all():
		var words := c.looks.words
		var missing := 0
		var count := 0
		var all: Array = words.after.values() + words.replies.values()
		for occasion: StringName in words.lines:
			all.append_array(words.lines[occasion])
		for s: String in all:
			count += 1
			missing += int(words.clip(s) == null)
		_check(count >= 45 and missing == (count if c.looks.id == &"bd" else 0), "%s: %d lines, %d not recorded" % [c.display_name, count, missing])
		_check(Banter.OCCASIONS.keys().all(func(o: StringName) -> bool: return words.lines.has(o)), "%s has a word for every occasion" % c.display_name)
		_check(ChapterData.ORDER.all(func(id: String) -> bool: return words.replies.has(StringName(id))), "%s answers Wren in every chapter" % c.display_name)
	for f in FavourData.all():
		var words := CharacterData.all().filter(func(c: CharacterData) -> bool: return c.looks.id == f.id)[0].looks.words as VoiceSet
		_check(f.id == &"bd" or (f.ask + f.thanks + [f.arrives]).all(func(s: String) -> bool: return words.clip(s) != null), "%s's favour is recorded" % f.id)
		for id: StringName in f.reward:
			_check(Items.has(id), "favour reward %s exists" % id)


func _test_banter() -> void:
	var talk := Banter.create(get_parent().story.radio)
	get_parent().add_child(talk)
	_player.role.choose(CharacterData.all()[4])
	_said.clear()
	await _wait(1.0)
	talk.wish(&"night")
	await _wait(1.0)
	_check(talk.said == [&"night"] and _said.size() == 1 and _said[0].begins_with(_player.role.data.display_name), "the player has a word about the night %s" % [_said])
	talk.wish(&"low")
	await _wait(1.0)
	_check(talk.said.size() == 1, "and then takes a breath")
	await _wait(30.0)
	for i in 5:
		Events.zombie_killed.emit(WALKER, false, Vector3.ZERO)
	await _wait(40.0)
	Settings.set_value("comments", false)
	_said.clear()
	talk.say(&"idle")
	_check(_said.is_empty(), "the setting keeps them quiet")
	Settings.set_value("comments", true)
	talk.radio.add("Wren", "Testing.", null)
	talk.wish(&"idle")
	talk._rest = 0.0
	await _wait(1.0)
	_check(_said.size() == 1 and _said[0].begins_with("Wren"), "nobody talks over the radio %s" % [_said])
	talk.queue_free()


func _test_shop() -> void:
	var store := get_tree().get_nodes_in_group("turret_counter")[0] as Node3D
	var shop := store.get_tree().current_scene.find_children("*", "TurretStore", true, false)[0] as TurretStore
	_player.inventory.take(&"scrap", 999)
	_check(not shop.buy(_player), "no turret without scrap")
	_player.inventory.add(Items.stack(&"scrap", 40))
	_player.inventory.add(Items.stack(&"rifle_ammo", 150))
	var ammo := _player.inventory.count(&"rifle_ammo")
	var counter: Interactable = shop.get_children().filter(func(n: Node) -> bool: return n is Interactable)[0]
	_check(await _stand_at(counter), "the turret counter can be reached")
	await _hold_key(counter)
	_check(_player.inventory.count(&"turret") == 1 and _player.inventory.count(&"scrap") == 22 and _player.inventory.count(&"rifle_ammo") == ammo - 30, "a turret costs 18 scrap and 30 rifle ammo")
	var root := get_tree().get_first_node_in_group("structure_root") as Node3D
	await _go(Vector3(0, 0.1, 30))
	var turret := Structure.spawn(root, Items.get_item(&"turret").structure, Transform3D(Basis.IDENTITY, Vector3(3, 0, 30))) as TurretStructure
	await _wait(0.3)
	var full := turret.gun.rounds
	var z := _manager.spawn(WALKER, Vector3(3, 0, 20), true)
	for i in 60:
		if not z.is_alive():
			break
		await _wait(0.1)
	_check(not z.is_alive() and turret.gun.rounds < full, "the placed turret shoots zombies (%d of %d rounds left)" % [turret.gun.rounds, full])
	turret.gun.rounds = 10
	turret.reload(_player)
	_check(turret.gun.rounds > 10, "and takes rifle ammo (%d)" % turret.gun.rounds)
	turret.queue_free()


func _test_shoulder() -> void:
	var rig := _player.camera_rig
	_check(rig.shoulder_side > 0.0, "the camera starts over the right shoulder")
	await _tap("aim_shoulder")
	_check(rig.shoulder_side > 0.0, "X does nothing without aiming")
	Input.action_press("aim")
	await _wait(0.3)
	await _tap("aim_shoulder")
	_check(rig.shoulder_side < 0.0, "X swaps shoulders while aiming")
	await _tap("aim_shoulder")
	_check(rig.shoulder_side > 0.0, "and back again")
	Input.action_release("aim")


func _kill(z: Zombie, head := false) -> void:
	var info := DamageInfo.create(99999.0, DamageInfo.Type.BULLET, z.global_position + Vector3.UP * 1.6, Vector3.FORWARD, _player)
	info.is_headshot = head
	z.health.take_damage(info)


## Stands beside it, looking at it. True if the prompt shows. Without an angle, tries all around.
func _stand_at(it: Interactable, angle := INF, away := 1.4) -> bool:
	for i in (8 if is_inf(angle) else 1):
		var a := i * PI / 4.0 if is_inf(angle) else angle
		for far: float in ([away] if not is_inf(angle) else [1.4, 2.2, 3.0]):
			var at := NavigationServer3D.map_get_closest_point(_manager.nav_map, it.global_position + Vector3(sin(a), 0, cos(a)) * far)
			if absf(at.y - it.global_position.y) > 2.0:
				continue
			await _go(at + Vector3.UP * 0.05)
			await _aim_at(it.global_position, 20)
			await _wait(0.15)
			await _aim_at(it.global_position, 8)
			if _player.interactor.focused == it:
				return true
	return false


func _hold_key(it: Interactable) -> void:
	var seconds := it.hold_time
	_send("interact", true)
	await _wait(seconds + 0.4)
	_send("interact", false)
	await _wait(0.1)


func _test_jobs() -> void:
	_player.role.choose(CharacterData.all()[0])
	await _go(Vector3(0, 0.1, 30))
	for kind: StringName in JobBoard.KINDS:
		var job := _board.start(kind)
		_check(job != null and job.title != "Job" and job.xp > 0, "job: %s can start" % kind)
		if job == null:
			continue
		var xp := _player.role.level * 100000 + _player.role.xp
		match kind:
			&"supply":
				await _wait(9.0)
				_check(is_zero_approx(job._crate.position.y), "the supply crate lands")
				Events.container_opened.emit(job._crate)
				await _wait(0.2)
				get_parent().get_node("InventoryScreen").close()       # the loot window has opened
			&"nest":
				for z: Zombie in job._left.keys():
					_kill(z)
			&"fuel":
				await _talk(_npc(&"affy"))
				_check(job.step == 1 and job._cans.size() == 3, "Affy sends the player for three cans")
				for spot: Node3D in get_tree().get_nodes_in_group("gas_can"):
					var probe := Interactable.create(Vector3(0.7, 0.8, 0.7), spot.global_position + Vector3.UP * 0.3, "Probe")
					job.add_child(probe)
					var near: Interactable = null
					for c: Interactable in job._cans.values():
						if c.global_position.distance_to(probe.global_position) < 0.1:
							near = c
					if near:
						probe.free()
						probe = near
					_check(await _stand_at(probe), "a gas can at %s can be reached" % spot.global_position)
					if not near:
						probe.free()
				for it: Interactable in job._cans.values():
					await _stand_at(it)
					await _hold_key(it)
				_check(job.found == 3 and job.step == 2, "three cans are picked up with the key (%d)" % job.found)
				var pour: Interactable = job.get_children().filter(func(n: Node) -> bool: return n is Interactable and not n.is_queued_for_deletion())[0]
				var sides := 0
				for i in 8:
					sides += int(await _stand_at(pour, i * PI / 4.0, 2.9))
				_check(sides >= 6, "the truck offers 'Fill the tank' all around (%d of 8 sides)" % sides)
				await _stand_at(pour)
				await _hold_key(pour)
				_check(not is_instance_valid(job) or job.is_done, "and holding the key fills it")
			&"radio":
				continue
			&"hunt":
				_kill(job._target)
			&"power":
				_player.inventory.add(Items.stack(&"scrap", 20))
				var board: Interactable = job.get_children().filter(func(n: Node) -> bool: return n is Interactable)[0]
				_check(await _stand_at(board), "the switchboard can be reached")
				var lights: StreetLights = get_tree().get_first_node_in_group("street_lights")
				var all := get_tree().get_nodes_in_group("street_lamp").size()
				var before := lights.lit_lamps().size()
				await _hold_key(board)
				await _wait(8.0)
				_check(before < all and lights.lit_lamps().size() >= all - 1 and lights._flicker.is_empty(), "the substation lights every street lamp, day or night (%d, now %d of %d)" % [before, lights.lit_lamps().size(), all])
				var again := StreetLights.new()
				add_child(again)
				_board.load_state({"finished": 0, "spent": [&"power"], "deck": _board._deck})
				await _wait(0.2)
				_check(again.powered and again.lit_lamps().size() == all, "also in a loaded game")
				again.queue_free()
			&"headshots":
				for i in 15:
					Events.zombie_killed.emit(WALKER, true, Vector3.ZERO)
		await _wait(0.2)
		_check((job.is_done if is_instance_valid(job) else true) and _board.find(kind) == null and _player.role.level * 100000 + _player.role.xp > xp, "job: %s can be finished" % kind)
		_manager.despawn_all()


func _test_long_jobs() -> void:
	var radio := _board.find(&"radio")
	var at := (get_tree().get_first_node_in_group("job_radio") as Node3D).global_position
	await _go(at + Vector3(0, 0.1, 1.0))
	var switch: Interactable = radio.find_children("*", "Interactable", true, false)[0]
	_check(await _stand_at(switch), "the transmitter can be reached")
	await _hold_key(switch)
	await _wait(20.0)
	_check(_manager.alive_count >= 6 and radio.fraction() > 0.3, "the transmitter draws them in (%d, %d%%)" % [_manager.alive_count, radio.fraction() * 100])
	await _wait(32.0)
	_check(_board.find(&"radio") == null, "the message gets out")
	_manager.despawn_all()


func _test_skip() -> void:
	_player.global_position = Vector3(0, 0.1, 30)
	_clock.set_time(1, 9.0)
	_clock.running = true
	_spawner._begin()
	await _wait(0.5)
	_check(_spawner.can_skip() and _clock.seconds_until_dusk() > 200.0, "it is a long day (%d s)" % _clock.seconds_until_dusk())
	Input.action_press("skip_wait")
	await _wait(0.25)
	_check(not _clock.hurrying, "a short press doesn't skip")
	await _wait(0.6)
	Input.action_release("skip_wait")
	_check(_clock.hurrying, "holding N skips the wait")
	await _wait(6.0)
	_check(_clock.is_night and _spawner.wave == 1 and _spawner.phase == WaveSpawner.Phase.SPAWNING and not _spawner.can_skip(), "night one starts within seconds")
	await _wait(25.0)
	_check(_spawner.size_of(1) >= 130 and _manager.alive_count >= 25, "and it is a big one (%d in all, %d alive)" % [_spawner.size_of(1), _manager.alive_count])
	_spawner.stop()
	_manager.despawn_all()
	_clock.running = false


func _test_escape() -> void:
	var out := get_parent().get_node("Extraction") as Extraction
	Events.wave_cleared.emit(9)
	_check(_spawner.config.last_wave == 10 and out.state == Extraction.State.CLOSED, "nine nights are not enough")
	Events.wave_cleared.emit(10)
	_check(out.state == Extraction.State.OPEN, "after ten nights the landing zone opens")
	var sides := 0
	for i in 8:
		sides += int(await _stand_at(out._radio, i * PI / 4.0, 1.9))
	_check(sides >= 6, "the radio at the landing zone can be used from all around (%d of 8 sides)" % sides)
	await _stand_at(out._radio)
	await _hold_key(out._radio)
	_check(out.state == Extraction.State.CALLED, "holding the key calls the helicopter")
	await _wait(12.0)
	_check(_spawner.phase == WaveSpawner.Phase.SIEGE and _manager.alive_count > 15, "calling it brings the horde (%d)" % _manager.alive_count)
	out.time_left = 17.0
	await _wait(20.0)
	_check(out.state == Extraction.State.LANDED, "the helicopter lands")
	var won := [false]
	Events.extracted.connect(func() -> void: won[0] = true)
	_player.health.invulnerable = true          # they are all around by now
	sides = 0
	for i in 8:
		sides += int(await _stand_at(out._door, i * PI / 4.0, 3.8))
	_check(sides >= 6, "the helicopter can be boarded from all around (%d of 8 sides)" % sides)
	_spawner.stop()                            # chargers and gasbags would knock the player off the step
	_manager.despawn_all()
	await _wait(0.5)
	await _stand_at(out._door, PI * 0.5, 3.8)
	await _hold_key(out._door)
	await _wait(6.0)
	var screen := get_parent().get_node_or_null("GameOver") as CanvasLayer
	_check(won[0] and not GameState.running and screen != null and screen.visible, "boarding wins the run")
	out.stay()
	await _wait(0.3)
	_check(GameState.running and _player.visible, "or the player can keep surviving")
