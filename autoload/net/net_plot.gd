## Time, weather, the horde's progress, and the story: all of it happens at the
## host's, and guests go through the same motions when they are told.
class_name NetPlot
extends Node

const EVENTS: Array[StringName] = [&"night_started", &"day_started", &"wave_incoming", &"wave_started", &"wave_cleared", &"wait_skipped"]

var _time := 0.0


func _ready() -> void:
	for event in EVENTS:
		if event == &"wave_incoming" or event == &"wave_started":
			Events.connect(event, func(a: Variant, b: Variant) -> void: _pass_on(event, [a, b]))
		else:
			Events.connect(event, func(a: Variant) -> void: _pass_on(event, [a]))


func clear() -> void:
	_time = 0.0


func _in_charge() -> bool:
	return Net.active and not Net.guest


func _game() -> Game:
	var game := get_tree().current_scene as Game
	return game if game and game.is_node_ready() else null


func _physics_process(delta: float) -> void:
	if not _in_charge() or multiplayer.get_peers().is_empty() or _game() == null:
		return
	_time -= delta
	if _time <= 0.0:
		_time = 0.5
		_tell_time()


func greet(id: int) -> void:
	if _game().story:
		_so_far.rpc_id(id, _game().story.found.keys(), _game().story.choices)


# ---------------------------------------------------------------- clock and horde

func _tell_time() -> void:
	var game := _game()
	var c := game.clock
	var s := game.spawner
	if c:
		_now.rpc([c.day, c.hour, c.running, c.speed, c.hurrying, c.rain, c.cover()], [s.wave, s.phase, s.remaining()],
				game.story.held() if game.story else -1.0, game.story.step if game.story else 0, game.story.given if game.story else {})


@rpc("authority", "unreliable_ordered", "call_remote", 5)
func _now(clock: Array, horde: Array, held: float, step: int, given: Dictionary) -> void:
	var game := _game()
	if game == null or game.clock == null:
		return
	game.clock.follow(clock)
	game.spawner.follow(horde)
	if game.story:
		game.story.follow(held, step)
		if game.story.step == step:
			game.story.given = given


func _pass_on(event: StringName, args: Array) -> void:
	if _in_charge():
		_tell_time()
		_happens.rpc(event, args)


@rpc("authority", "reliable")
func _happens(event: StringName, args: Array) -> void:
	var game := _game()
	if game == null or not event in EVENTS:
		return
	if event == &"night_started" or event == &"day_started":
		game.clock.turn(event == &"night_started")
	elif event == &"wave_started":
		game.spawner.wave = args[0]
		GameState.wave = args[0]
	Events.callv(&"emit_signal", [event] + args)


## Nobody has to wait for the host to press the button.
func skip_wait() -> void:
	_skip.rpc_id(1)


@rpc("any_peer", "reliable")
func _skip() -> void:
	if _in_charge() and _game():
		_game().spawner.skip_wait()


# ---------------------------------------------------------------- story

func chapter_done(step: int, choices: Dictionary) -> void:
	if _in_charge():
		_chapter.rpc(step, choices)


@rpc("authority", "reliable")
func _chapter(step: int, choices: Dictionary) -> void:
	var game := _game()
	if game and game.story and game.story.step == step:
		game.story.choices = choices
		game.story.finish()


## Guest: did what the step asks for, or gave this answer.
func act_chapter(number := 0) -> void:
	_act.rpc_id(1, number, _game().story.step)


@rpc("any_peer", "reliable")
func _act(number: int, step: int) -> void:
	if _in_charge() and _game() and _game().story and _game().story.step == step:
		_game().story.act(number)


## Guest: put this down at the tower. It is out of their backpack already.
func bring(what: Dictionary) -> void:
	_bring.rpc_id(1, what)


@rpc("any_peer", "reliable")
func _bring(what: Dictionary) -> void:
	if _in_charge() and _game() and _game().story:
		_game().story.bring(what)


## What happened while the newcomer was still loading.
@rpc("authority", "reliable")
func _so_far(pages: Array, choices: Dictionary) -> void:
	var game := _game()
	if game == null or game.story == null:
		return
	game.story.choices = choices
	for id: StringName in pages:
		game.story.found[id] = true


## It says something that isn't part of a chapter: everybody hears the same.
func chat(topic: StringName, index: int) -> void:
	if Net.active:
		_chat.rpc(topic, index)


@rpc("any_peer", "reliable")
func _chat(topic: StringName, index: int) -> void:
	if _game() and _game().story and StoryLine.RADIO.get(topic) is Array:
		var lines: Array = StoryLine.RADIO.get(topic)
		if index >= 0 and index < lines.size():
			_game().story.radio.add(Radio.WHO, lines[index], null, 0.5)


## Something odd happens in town (see OddTown): the host says what, and it happens everywhere.
func odd(what: StringName, args: Array) -> void:
	if _in_charge():
		_odd.rpc(what, args)


@rpc("authority", "reliable")
func _odd(what: StringName, args: Array) -> void:
	if _game() and _game().story:
		_game().story.odd.happen(what, args)


## Guest: left something on the shelf. It is out of their backpack already.
func pay_shelf() -> void:
	_paid.rpc_id(1)


@rpc("any_peer", "reliable")
func _paid() -> void:
	if _in_charge() and _game() and _game().story:
		_game().story.odd.paid()


## Whatever one of them reads, all of them know.
func page(id: StringName) -> void:
	if Net.active:
		_page.rpc(id)


@rpc("any_peer", "reliable")
func _page(id: StringName) -> void:
	if _game() and _game().story:
		_game().story.hear_of(id, Net.name_of(multiplayer.get_remote_sender_id()))
