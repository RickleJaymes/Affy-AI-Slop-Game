## Three small things to get done besides the way over the wall, always. One done is a little help and a new one in its
## place, a bit harder. Every third one teaches something: a hand of three (RunBoons).
class_name SmallGoals
extends Node

signal changed

const AT_ONCE := 3
const PER_LESSON := 3
const PAYS := 60                      ## experience, and more for each one before it
const PAYS_MORE := 12
const HARDER_EVERY := 3
## id -> [text, how many at first, how many more each time it gets harder, most]
const KINDS := {
	&"quiet": ["Take %d of them from behind", 2, 1, 6],
	&"search": ["Search %d places with nobody after you", 6, 2, 14],
	&"slip": ["Shake off what is after you, %d times", 1, 1, 4],
	&"heads": ["Hit %d of them in the head for good", 2, 1, 8],
	&"craft": ["Make %d things", 2, 1, 6],
	&"streak": ["Get to %d unseen in a row", 5, 3, 20],
	&"clean": ["%d minutes on the move without a scratch", 3, 1, 8],
	&"close": ["Put down %d with what is in your hands, no bullets", 2, 1, 7],
}
const GIFTS := [[&"bandage", 1], [&"scrap", 10], [&"wood", 8], [&"tape", 2], [&"cloth", 4], [&"alcohol", 1], [&"nails", 8]]

var open: Array[Dictionary] = []      ## kind, need, have
var done := 0

var _wait := 0.0

@onready var _player := get_parent() as Player


func _ready() -> void:
	if _player is Teammate:
		set_physics_process(false)
		return
	Events.quiet_kill.connect(count.bind(&"quiet"))
	Events.slipped_away.connect(count.bind(&"slip"))
	Events.item_crafted.connect(func(_id: StringName) -> void: count(&"craft"))
	Events.container_searched.connect(func() -> void:
		if not _player.unseen.hunted:
			count(&"search"))
	Events.zombie_killed.connect(func(_z: ZombieData, head: bool, _at: Vector3) -> void:
		if Net.others_kill:
			return
		if head:
			count(&"heads")
		if _player.weapons.current and _player.weapons.current.is_melee() and not _player.takedown.active():
			count(&"close"))
	Events.player_damaged.connect(func(_i: DamageInfo) -> void: _reset(&"clean"))
	var unseen: Unseen = $"../Unseen"
	unseen.changed.connect(func(_up: bool) -> void: _set_to(&"streak", unseen.count))


func _physics_process(delta: float) -> void:
	if not GameState.running or _player.role.data == null:
		return
	while open.size() < AT_ONCE:
		_add_one()
	if _player.get_horizontal_speed() > 0.8:
		_wait += delta
		if _wait >= 60.0:
			_wait = 0.0
			count(&"clean")


static func text(g: Dictionary) -> String:
	var line: String = KINDS[g.kind][0] % g.need
	return line.replace("1 times", "once").replace("1 things", "something")


func count(kind: StringName) -> void:
	for g in open:
		if g.kind == kind:
			_set_to(kind, g.have + 1)
			return


func _set_to(kind: StringName, have: int) -> void:
	for g in open:
		if g.kind != kind or g.have == have:
			continue
		var further: bool = have > g.have
		g.have = have
		if have >= g.need:
			_finish(g)
		elif further and kind != &"streak":
			Events.notice.emit("%s  ·  %d of %d" % [text(g), have, g.need], Events.NOTICE_INFO)
		changed.emit()
		return


func _reset(kind: StringName) -> void:
	_wait = 0.0
	_set_to(kind, 0)


func _finish(g: Dictionary) -> void:
	open.erase(g)
	done += 1
	Records.add("goals")
	var gift: Array = GIFTS.pick_random()
	Events.notice.emit("Done: %s" % text(g), Events.NOTICE_ITEM)
	Unseen.give(_player, gift[0], gift[1])
	_player.role.add_xp(PAYS + PAYS_MORE * done)
	if done % PER_LESSON == 0:
		_player.boons.earn()
	_add_one(g.kind)


func _add_one(not_this := &"") -> void:
	var kinds := KINDS.keys().filter(func(k: StringName) -> bool: return k != not_this and not open.any(func(g: Dictionary) -> bool: return g.kind == k))
	var kind: StringName = kinds.pick_random()
	var k: Array = KINDS[kind]
	@warning_ignore("integer_division")
	var need := mini(k[1] + k[2] * (done / HARDER_EVERY), k[3])
	if kind == &"streak":                    # further than one is already
		need = maxi(need, _player.unseen.count + 3)
	open.append({"kind": kind, "need": need, "have": _player.unseen.count if kind == &"streak" else 0})
	changed.emit()


func save_state() -> Dictionary:
	return {"open": open.duplicate(true), "done": done}


func load_state(s: Dictionary) -> void:
	open.assign(s.get("open", []).filter(func(g: Dictionary) -> bool: return KINDS.has(g.kind)))
	done = s.get("done", 0)
	changed.emit()
