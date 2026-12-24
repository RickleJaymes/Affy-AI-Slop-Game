## What the townspeople want back, and what it is worth: everybody who got a favour turns up at the
## landing zone with a gun when the helicopter is called.
class_name Favours
extends Node3D

enum Step { UNASKED, LOOKING, CARRYING, DONE }

const COLOR := Color(0.8, 0.64, 0.96)
const DONE_SOUND := preload("res://assets/audio/generated/craft_done.wav")
const GUESTS := 4                    ## zombies who hear the thing being taken
const FIRST_FRIEND := 6.0            ## seconds after the call
const NEXT_FRIEND := 7.0

var story: StoryLine
## Off in tests that want people to say their line and nothing else.
var active := true
var all := FavourData.all()
var steps := {}                      ## who -> Step
var allies: Array[Ally] = []

var _player: Player
var _people := {}                    # who -> Npc
var _ways := {}                      # who -> Waypoint
var _things := {}                    # who -> Interactable
var _way_out: Extraction
var _coming: Array[FavourData] = []
var _next := 0.0


func _ready() -> void:
	add_to_group("favours")
	_player = get_tree().get_first_node_in_group("player") as Player
	_meet.call_deferred()


func _meet() -> void:
	for n: Npc in get_tree().get_nodes_in_group("npc"):
		_people[n.data.id] = n
		n.errand = _on_talk.bind(n)
		n.story = story
	_way_out = get_tree().get_first_node_in_group("extraction") as Extraction
	if _way_out:
		_way_out.called.connect(_gather)
		_way_out.reopened.connect(_go_home)
	for f in all:
		_resume(f)


func step_of(f: FavourData) -> Step:
	return steps.get(f.id, Step.UNASKED)


## Asked for and not brought back yet.
func open() -> Array[FavourData]:
	return all.filter(func(f: FavourData) -> bool: return step_of(f) in [Step.LOOKING, Step.CARRYING])


func hint(f: FavourData) -> String:
	return f.hint if step_of(f) == Step.LOOKING else "%s: back to %s" % [f.thing.trim_prefix("the ").capitalize(), _people[f.id].data.display_name]


func endings() -> Array[String]:
	var list: Array[String] = []
	for f in all:
		if step_of(f) == Step.DONE:
			list.append(f.later)
	return list


## What they say on top of the usual when they are talked to.
func _on_talk(n: Npc) -> Array[String]:
	if not active:
		return []
	for f in all:
		if f.id != n.data.id:
			continue
		match step_of(f):
			Step.UNASKED:
				if n.talks >= f.talks and get_tree().get_first_node_in_group("favour_" + f.id):
					steps[f.id] = Step.LOOKING
					Net.plot.favour(f.id, Step.LOOKING)
					_resume(f)
					return f.ask
			Step.CARRYING:
				Net.plot.favour(f.id, Step.DONE)
				_finish(f)
				return f.thanks
	return []


## A friend got one step further with it.
func hear(id: StringName, step: int) -> void:
	for f in all:
		if f.id != id or step <= step_of(f):
			continue
		if step == Step.DONE:
			_finish(f)
			continue
		steps[id] = step
		_resume(f)
		if step == Step.CARRYING:
			Events.notice.emit(f.found, Events.NOTICE_ITEM)
			if not Net.guest:
				story.invite(GUESTS)


## Puts into the world what belongs to the current step.
func _resume(f: FavourData) -> void:
	_clear(f)
	var place := get_tree().get_first_node_in_group("favour_" + f.id) as Node3D
	if step_of(f) == Step.LOOKING and place:
		var it := Interactable.create(Vector3(0.7, 0.7, 0.7), place.global_position + Vector3.UP * 0.15, "Take " + f.thing)
		it.hold_time = 0.8
		it.around_solid = true
		it.interacted.connect(func(_p: Player) -> void: _take(f))
		it.rotation.y = place.global_rotation.y
		add_child(it)
		var thing := Keepsake.make(f.id)
		thing.position.y = -0.15
		it.add_child(thing)
		_things[f.id] = it
		_ways[f.id] = Waypoint.create(self, f.label, COLOR, place.global_position + Vector3.UP * 0.8)
	elif step_of(f) == Step.CARRYING and _people.has(f.id):
		_ways[f.id] = Waypoint.create(self, (_people[f.id].data.display_name as String).to_upper(), COLOR, _people[f.id].global_position + Vector3.UP * 2.2)


func _clear(f: FavourData) -> void:
	for d: Dictionary in [_ways, _things]:
		if is_instance_valid(d.get(f.id)):
			d[f.id].queue_free()
		d.erase(f.id)


func _take(f: FavourData) -> void:
	steps[f.id] = Step.CARRYING
	Net.plot.favour(f.id, Step.CARRYING)
	AudioManager.play_2d(Pickup.PICKUP_SOUND, -6.0)
	Events.notice.emit(f.found, Events.NOTICE_ITEM)
	story.invite(GUESTS)
	_resume(f)


func _finish(f: FavourData) -> void:
	steps[f.id] = Step.DONE
	_clear(f)
	story.hand_out(f.reward)
	_player.role.add_xp(f.xp)
	AudioManager.play_2d(DONE_SOUND, -5.0)
	Events.notice.emit("%s won't forget that" % _people[f.id].data.display_name, Events.NOTICE_ITEM)


# ---------------------------------------------------------------- the last stand

func _gather() -> void:
	_coming = all.filter(func(f: FavourData) -> bool: return step_of(f) == Step.DONE)
	_next = FIRST_FRIEND


func _physics_process(delta: float) -> void:
	if _coming.is_empty() or not GameState.running:
		return
	_next -= delta
	if _next <= 0.0:
		_next = NEXT_FRIEND
		_arrive(_coming.pop_front())


## Out of the smoke, next to the pad, never in front of the helicopter's doors.
func _arrive(f: FavourData) -> void:
	var a := TAU * (all.find(f) + 0.5) / all.size()
	var at := _way_out.pad() + Vector3(cos(a), 0, sin(a)) * 9.0
	var ground := NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, at)
	if ground.y < 0.6 and ground.distance_to(at) < 5.0:
		at = ground
	var n := Ally.join(self, _people[f.id].data, at, f.weapon)
	allies.append(n)
	SkillFx.dust(self, at, 1.6)
	story.radio.add(n.data.display_name, f.arrives, n.data.words.clip(f.arrives))


func _go_home() -> void:
	_coming.clear()
	for n in allies:
		n.queue_free()
	allies.clear()


func save_state() -> Dictionary:
	return steps.duplicate()


func load_state(s: Dictionary) -> void:
	steps = s.duplicate()
	if not _people.is_empty():
		for f in all:
			_resume(f)
