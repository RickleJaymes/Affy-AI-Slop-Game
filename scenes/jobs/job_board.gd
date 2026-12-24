## Hands out side jobs: a couple at a time, never the same kind twice in a row.
class_name JobBoard
extends Node3D

const KINDS := {
	&"supply": preload("res://scenes/jobs/supply_job.gd"),
	&"nest": preload("res://scenes/jobs/nest_job.gd"),
	&"fuel": preload("res://scenes/jobs/fuel_job.gd"),
	&"radio": preload("res://scenes/jobs/radio_job.gd"),
	&"hunt": preload("res://scenes/jobs/hunt_job.gd"),
	&"power": preload("res://scenes/jobs/power_job.gd"),
	&"headshots": preload("res://scenes/jobs/headshot_job.gd"),
}
const MAX_ACTIVE := 2
const FIRST_AFTER := 25.0
const NEXT_AFTER := 35.0

## Off in tests, which start jobs themselves.
var automatic := true
var active: Array[Job] = []
var finished := 0

var _deck: Array[StringName] = []
var _spent := {}             # kinds that only happen once
var _timer := FIRST_AFTER


func _ready() -> void:
	add_to_group("job_board")
	_deck = [&"headshots", &"supply", &"fuel", &"nest", &"power", &"radio", &"hunt"]
	Events.job_finished.connect(func(job: Job) -> void:
		finished += 1
		active.erase(job))
	# Talking to Affy first gets the ball rolling as well.
	_listen_to_affy.call_deferred()


func _physics_process(delta: float) -> void:
	if Net.guest or not automatic or not GameState.running or active.size() >= MAX_ACTIVE:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = NEXT_AFTER
		start(_draw_card())


func start(kind: StringName) -> Job:
	var job: Job = KINDS[kind].new()
	add_child(job)
	if not job.start(self):
		job.queue_free()
		return null
	if job.once:
		_spent[kind] = true
	active.append(job)
	Events.job_started.emit(job)
	return job


func find(kind: StringName) -> Job:
	for job in active:
		if job.id == kind:
			return job
	return null


func _draw_card() -> StringName:
	for i in _deck.size():
		var kind: StringName = _deck.pop_front()
		_deck.append(kind)
		if not _spent.has(kind) and find(kind) == null:
			return kind
	return &"supply"


func _listen_to_affy() -> void:
	for n: Npc in get_tree().get_nodes_in_group("npc"):
		if n.data.id == &"affy":
			n.talked.connect(func() -> void:
				if Net.guest:
					Net.plot.affy_talked()
				else:
					affy_talked())


## Either gets the job going, or gets it to the next step.
func affy_talked() -> void:
	var job := find(&"fuel")
	if job == null and automatic and not _spent.has(&"fuel"):
		job = start(&"fuel")
	if job:
		job.talked()


## Guest: the host has this job, so it is on the list here, too.
func mirror(kind: StringName) -> Job:
	var job: Job = KINDS[kind].new()
	job.remote = true
	job.board = self
	job.player = get_tree().get_first_node_in_group("player") as Player
	job.manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	add_child(job)
	active.append(job)
	Events.job_started.emit(job)
	return job


## Jobs in progress aren't saved; they come up again later.
func save_state() -> Dictionary:
	var spent := _spent.keys().filter(func(kind: StringName) -> bool: return find(kind) == null)
	return {"finished": finished, "spent": spent, "deck": _deck.duplicate()}


func load_state(s: Dictionary) -> void:
	finished = s.finished
	_deck.assign(s.deck)
	for kind: StringName in s.spent:
		_spent[kind] = true
	if _spent.has(&"power"):
		get_tree().call_group("street_lights", "restore_power")
	if _spent.has(&"fuel"):
		KINDS[&"fuel"].run_truck(get_tree())
