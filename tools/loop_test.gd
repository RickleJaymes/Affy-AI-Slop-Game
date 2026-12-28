## Automated test of what keeps one going: the unseen streak, the small goals, and how blows feel.
## Run: godot --headless --fixed-fps 60 --path . -- --loop-test
extends "res://tools/test_base.gd"

const WALKER := preload("res://resources/zombies/walker.tres")
const LANE := Vector3(56, 0.05, 14)        ## open ground

var _manager: ZombieManager
var _notes: Array[String] = []


func _run() -> void:
	seed(4)
	_manager = get_parent().get_node("Zombies")
	while not _manager.is_ready_to_spawn():
		await get_tree().physics_frame
	Events.notice.connect(func(text: String, _c: Color) -> void: _notes.append(text))
	_player.role.choose(CharacterData.find(&"affy"))
	_player.global_position = LANE
	await _wait(0.5)
	await _test_streak()
	await _test_goals()
	await _test_blows()


func _test_streak() -> void:
	var u := _player.unseen
	_manager.despawn_all()
	_check(u.count == 0 and u.factor() == 1.0, "nothing yet")
	Events.quiet_kill.emit()
	Events.container_searched.emit()
	_check(u.count == 2 and is_equal_approx(u.factor(), 1.2), "a quiet kill and a place searched: 2, and 20%% more experience (%d, %.2f)" % [u.count, u.factor()])
	var z := _manager.spawn(WALKER, LANE + Vector3(0, 0, -22), true)
	z.alarm = 1.0
	z.change_state(&"chase")
	await _until(func() -> bool: return u.hunted, 2.0)
	_check(u.hunted and u.count == 2, "being seen doesn't end it")
	Events.container_searched.emit()
	_check(u.count == 2, "but nothing is searched unseen with one of them after you")
	await _wait(2.0)
	z.alarm = 0.0
	z.hunting = false
	_player.global_position = LANE + Vector3(0, 0, 25)
	z.change_state(&"idle")
	await _until(func() -> bool: return u.count > 2, 4.0)
	_check(u.count == 2 + Unseen.SLIPPED, "getting away is worth %d (%d)" % [Unseen.SLIPPED, u.count])
	var had := _things()
	Events.quiet_kill.emit()
	_check(u.count == 5 and _things() > had, "the fifth brings something extra")
	_player.health.take_damage(DamageInfo.create(1.0, DamageInfo.Type.STARVATION, _player.global_position, Vector3.FORWARD, null))
	_check(u.count == 5, "hunger doesn't end it")
	_player.health.take_damage(DamageInfo.create(4.0, DamageInfo.Type.ZOMBIE, _player.global_position, Vector3.FORWARD, null))
	_check(u.count == 0 and u.best == 5, "a blow does, and the best one is remembered")
	_player.unseen.add(3)
	var saved := _player.save_state()
	u.count = 0
	u.load_state(saved.unseen)
	_check(u.count == 3 and u.best == 5, "and it is saved")


func _things() -> int:
	var n := 0
	for s in _player.inventory.slots:
		n += s.count if s else 0
	return n


func _test_goals() -> void:
	var g := _player.goals
	await _wait(0.1)
	_check(g.open.size() == SmallGoals.AT_ONCE, "three small goals")
	var kinds := {}
	for i in 60:
		g._finish(g.open[0])
		kinds[g.open[-1].kind] = true
		if g.open.size() != 3 or g.open[0].kind == g.open[1].kind or g.open[1].kind == g.open[2].kind or g.open[0].kind == g.open[2].kind:
			_check(false, "always three different ones")
			break
	_check(kinds.size() == SmallGoals.KINDS.size(), "every kind comes up")
	for one in g.open:
		_check(one.need <= SmallGoals.KINDS[one.kind][3] or one.kind == &"streak", "never more than can be done: %s" % SmallGoals.text(one))
	_player.role.level = 3                     # sixty of them make a master of anybody
	g.done = 2
	g.open.assign([{"kind": &"search", "need": 2, "have": 0}, {"kind": &"clean", "need": 3, "have": 2}, {"kind": &"heads", "need": 2, "have": 0}])
	_player.boons.pending.clear()
	_player.boons.hand.clear()
	var xp := _player.role.xp + _player.role.level * 100000
	_player.unseen.hunted = false
	Events.container_searched.emit()
	_check(g.open[0].have == 1, "one of two")
	Events.player_damaged.emit(DamageInfo.create(1.0, DamageInfo.Type.ZOMBIE, LANE, Vector3.FORWARD, null))
	_check(g.open[1].have == 0, "a scratch starts that one over")
	var saved := g.save_state()
	g.load_state(saved)
	_check(g.open.size() == 3 and g.open[0].have == 1 and g.done == 2, "they are saved")
	_player.unseen.hunted = false
	Events.container_searched.emit()
	_check(g.done == 3 and g.open.size() == 3 and not g.open.any(func(o: Dictionary) -> bool: return o.kind == &"search"), "done: another one takes its place")
	_check(_player.role.xp + _player.role.level * 100000 > xp, "it pays")
	_check(_player.boons.hand.size() == RunBoons.HAND, "and the third one teaches something")
	_player.boons.hand.clear()
	_player.boons.pending.clear()


func _test_blows() -> void:
	_manager.despawn_all()
	var inv := _player.inventory
	inv.clear()
	inv.add(Items.stack(&"bat", 1))
	_player.weapons.unequip()
	_player.weapons.equip(0)
	await _wait(1.2)
	var w := _player.weapons
	var swings := [0]
	w.swung.connect(func(_clip: StringName) -> void: swings[0] += 1)
	await _tap("fire")
	await _until(func() -> bool: return w.state != WeaponHolder.State.SWINGING and w._recover < 0.2, 3.0)
	await _tap("fire")
	await _wait(0.4)
	_check(swings[0] == 2, "a click a moment too early still swings (%d)" % swings[0])
	await _wait(2.0)
	_check(swings[0] == 2, "once")
