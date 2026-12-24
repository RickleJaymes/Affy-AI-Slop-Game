## Time, weather, the horde's progress, story, side jobs and the way out: all of it happens at the
## host's, and guests go through the same motions when they are told.
class_name NetPlot
extends Node

const EVENTS: Array[StringName] = [&"night_started", &"day_started", &"wave_incoming", &"wave_started", &"wave_cleared", &"wait_skipped"]

var _time := 0.0
var _jobs_time := 0.0
var _jobs_sent := {}                  # kind -> last state told


func _ready() -> void:
	for event in EVENTS:
		if event == &"wave_incoming" or event == &"wave_started":
			Events.connect(event, func(a: Variant, b: Variant) -> void: _pass_on(event, [a, b]))
		else:
			Events.connect(event, func(a: Variant) -> void: _pass_on(event, [a]))
	Events.job_started.connect(func(_job: Job) -> void: _jobs_time = 0.0)
	Events.job_finished.connect(func(job: Job) -> void:
		if _in_charge():
			_jobs_sent.erase(job.id)
			_job_done.rpc(job.id))


func clear() -> void:
	_jobs_sent.clear()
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
	_jobs_time -= delta
	if _jobs_time <= 0.0:
		_jobs_time = 0.4
		_tell_jobs()


func greet(id: int) -> void:
	_nights_done.rpc_id(id, _game().spawner.nights_done())
	if _game().story:
		_so_far.rpc_id(id, _game().story.found.keys(), _game().story.favours.steps, _game().jobs.finished)
	for job in _game().jobs.active:
		_job.rpc_id(id, job.id, job.brief())
	var out := _game().extraction
	if out and out.state in [Extraction.State.CALLED, Extraction.State.LANDED]:
		_way.rpc_id(id, &"call")


## A newcomer gets a find for every night the others have behind them.
@rpc("authority", "reliable")
func _nights_done(count: int) -> void:
	if _game() and count > 0:
		_game().player.boons.reward_night(count)


# ---------------------------------------------------------------- clock and horde

func _tell_time() -> void:
	var game := _game()
	var c := game.clock
	var s := game.spawner
	var e := game.extraction
	if c:
		_now.rpc([c.day, c.hour, c.running, c.speed, c.hurrying, c.rain, c.cover()], [s.wave, s.phase, s.remaining()],
				e.time_left if e else 0.0, game.story.held() if game.story else -1.0, game.story.step if game.story else 0)


@rpc("authority", "unreliable_ordered", "call_remote", 5)
func _now(clock: Array, horde: Array, heli: float, held: float, step: int) -> void:
	var game := _game()
	if game == null or game.clock == null:
		return
	game.clock.follow(clock)
	game.spawner.follow(horde)
	if game.extraction:
		game.extraction.time_left = heli
	if game.story:
		game.story.follow(held, step)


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


# ---------------------------------------------------------------- side jobs

func _tell_jobs() -> void:
	for job in _game().jobs.active:
		var now := job.brief()
		if _jobs_sent.get(job.id) != now:
			_jobs_sent[job.id] = now
			_job.rpc(job.id, now)


@rpc("authority", "reliable")
func _job(kind: StringName, state: Dictionary) -> void:
	var game := _game()
	if game == null or not JobBoard.KINDS.has(kind):
		return
	var job := game.jobs.find(kind)
	if job == null:
		job = game.jobs.mirror(kind)
	job.follow(state)


@rpc("authority", "reliable")
func _job_done(kind: StringName) -> void:
	var game := _game()
	var job := game.jobs.find(kind) if game else null
	if job:
		job.finish()


## Guest: does what a job asks for. The host's job reacts.
func ask_job(job: Job, what: StringName, number := 0) -> void:
	_job_asked.rpc_id(1, job.id, what, number)


@rpc("any_peer", "reliable")
func _job_asked(kind: StringName, what: StringName, number: int) -> void:
	var game := _game()
	var job := game.jobs.find(kind) if game and _in_charge() else null
	if job and not job.is_done:
		job.act(what, number)
		_jobs_time = 0.0


func affy_talked() -> void:
	_affy.rpc_id(1)


@rpc("any_peer", "reliable")
func _affy() -> void:
	if _in_charge() and _game():
		_game().jobs.affy_talked()


# ---------------------------------------------------------------- story

func chapter_done(step: int) -> void:
	if _in_charge():
		_chapter.rpc(step)


@rpc("authority", "reliable")
func _chapter(step: int) -> void:
	var game := _game()
	if game and game.story and game.story.step == step:
		game.story.finish()


## Guest: did what the chapter asks for.
func act_chapter() -> void:
	_act.rpc_id(1)


@rpc("any_peer", "reliable")
func _act() -> void:
	if _in_charge() and _game() and _game().story:
		_game().story.act()


## What happened while the newcomer was still loading.
@rpc("authority", "reliable")
func _so_far(pages: Array, favours: Dictionary, jobs_done: int) -> void:
	var game := _game()
	if game == null or game.story == null:
		return
	game.jobs.finished = jobs_done
	for id: StringName in pages:
		game.story.found[id] = true
	for id: StringName in favours:
		game.story.favours.hear(id, favours[id])


## Wren says something that isn't part of a chapter: everybody hears the same.
func chat(topic: StringName, index: int) -> void:
	if Net.active:
		_chat.rpc(topic, index)


@rpc("any_peer", "reliable")
func _chat(topic: StringName, index: int) -> void:
	if _game() and _game().story and StoryLine.RADIO.get(topic) is Array:
		_game().story.radio.say_one(topic, StoryLine.RADIO.get(topic), index, 0.5)


## Whoever stands close by hears what somebody in town tells a friend.
func npc_said(who: StringName, line: String) -> void:
	if Net.active:
		_npc_said.rpc(who, line)


@rpc("any_peer", "reliable")
func _npc_said(who: StringName, line: String) -> void:
	for n: Npc in get_tree().get_nodes_in_group("npc"):
		if n.data.id == who:
			n.overheard(line)


## They remember having talked, no matter to whom.
func npc_talked(who: StringName, times: int) -> void:
	if Net.active:
		_npc_talked.rpc(who, times)


@rpc("any_peer", "reliable")
func _npc_talked(who: StringName, times: int) -> void:
	for n: Npc in get_tree().get_nodes_in_group("npc"):
		if n.data.id == who:
			n.talks = maxi(n.talks, times)


## Whatever one of them reads, all of them know.
func page(id: StringName) -> void:
	if Net.active:
		_page.rpc(id)


@rpc("any_peer", "reliable")
func _page(id: StringName) -> void:
	if _game() and _game().story:
		_game().story.hear_of(id, Net.name_of(multiplayer.get_remote_sender_id()))


func favour(id: StringName, step: int) -> void:
	if Net.active:
		_favour.rpc(id, step)


@rpc("any_peer", "reliable")
func _favour(id: StringName, step: int) -> void:
	if _game() and _game().story:
		_game().story.favours.hear(id, step)


# ---------------------------------------------------------------- the way out

## `what`: call, board or stay. Guests ask, the host does it and tells everybody.
func way_out(what: StringName) -> void:
	if Net.guest:
		_way_asked.rpc_id(1, what)
	elif Net.active:
		_way.rpc(what)


@rpc("any_peer", "reliable")
func _way_asked(what: StringName) -> void:
	var game := _game()
	if not _in_charge() or game == null or game.extraction == null:
		return
	if what == &"call":
		game.extraction.call_helicopter()
	elif what == &"board":
		game.extraction.board()


@rpc("authority", "reliable")
func _way(what: StringName) -> void:
	var game := _game()
	if game and game.extraction:
		game.extraction.follow(what)
