## The other players: tells everybody where the own player is and what it does, and moves the friends'
## bodies the same way. Blows a friend's body takes here are passed on to whoever plays it.
class_name NetCrew
extends Node

const EVERY := 3                      ## physics ticks between two reports about the own player

var mates := {}                       ## peer id -> Teammate
var lifeline: Lifeline                ## of the own player

var _me: Player
var _role_sent := 0
var _wiped := false
var _tick := 0


func remove(id: int) -> void:
	var mate: Variant = mates.get(id)
	mates.erase(id)
	if is_instance_valid(mate):
		mate.remove_from_group("teammate")
		mate.queue_free()


func clear() -> void:
	for id: int in mates.keys():
		remove(id)
	_me = null
	_wiped = false


## The own character is dressed and standing in the town.
func start(player: Player) -> void:
	_me = player
	_wiped = false
	_role_sent = 0
	lifeline = Lifeline.new()
	lifeline.player = player
	player.add_child(lifeline)
	var w := player.weapons
	w.clip_played.connect(func(id: StringName, length: float, loading: bool) -> void:
		if Net.active and not Net.ghost:
			_clip.rpc(id, length, loading))
	w.swung.connect(func(id: StringName) -> void:
		if Net.active:
			_swing.rpc(id))
	player.pointer.pointed.connect(func(at: Vector3, what: String) -> void:
		if Net.active:
			_point.rpc(at, what))
	player.push_off.shoved.connect(func() -> void:
		if Net.active:
			_push_off.rpc())
	w.shot.connect(func(ends: PackedVector3Array) -> void:
		if Net.active:
			_shot.rpc(ends))
	player.role.skill_used.connect(func(index: int, lasts: float) -> void:
		if Net.active:
			_skill.rpc(index, lasts, player.camera_rig.camera.global_transform, player.global_position))
	player.role.skill_ended.connect(func(index: int) -> void:
		if Net.active:
			_skill_over.rpc(index))
	player.takedown.began.connect(func(z: Zombie, seconds: float) -> void:
		var blade := Takedown.blade_of(player)
		if Net.active:
			_hold.rpc(SurvivorModel.Hold.KILL, z.index, seconds, blade.item.id if blade else &""))
	player.struggle.started.connect(func() -> void:
		if Net.active:
			_hold.rpc(SurvivorModel.Hold.FEND, player.struggle.zombie.index, player.struggle.left, &""))
	player.struggle.ended.connect(func(_bitten: bool) -> void:
		if Net.active:
			_hold.rpc(SurvivorModel.Hold.NONE, 0, 0.0, &""))
	player.takedown.hauled.connect(func(z: Zombie, seconds: float) -> void:
		if Net.active:
			_hold.rpc(SurvivorModel.Hold.DRAG, z.index, seconds, &""))
	player.takedown.finished.connect(func(_killed: bool) -> void:
		if Net.active:
			_hold.rpc(SurvivorModel.Hold.NONE, 0, 0.0, &""))
	player.item_use.thrown.connect(func(item: StringName, from: Vector3, speed: Vector3) -> void:
		if Net.active:
			_throw.rpc(item, from, speed))


## Bodies for everybody who is in, none for those who left.
func match_roster() -> void:
	var game := get_tree().current_scene as Game
	for id: int in mates.keys():
		if not Net.roster.has(id) or not Net.roster[id].in_game or not is_instance_valid(mates[id]):
			remove(id)
	if game == null or not game.is_node_ready():
		return
	for id: int in Net.roster:
		if id == Net.my_id() or not Net.roster[id].in_game or mates.has(id):
			continue
		var mate := Teammate.create(id)
		mate.position = game.player.global_position if game.player else Vector3.ZERO
		game.add_child(mate)
		mate.become(CharacterData.find(Net.roster[id].character), [], {})
		mates[id] = mate
		Graphics.settle()
		_role_sent = 0                       # tell the newcomer about the own perks


## Where somebody new comes in: next to the host, or next to who is still standing.
func spot_near_host() -> Vector3:
	var who := Party.standing(get_tree())[0]
	return beside(who)


static func beside(who: Player) -> Vector3:
	var map := who.get_world_3d().navigation_map
	for i in 12:
		var spot := who.global_position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0) * (1.6 + 0.1 * i)
		var ground := Ground.nearest(map, spot)
		if absf(ground.y - who.global_position.y) < 0.8 and Vector2(ground.x - spot.x, ground.z - spot.z).length() < 0.4:
			return ground
	return who.global_position


func _physics_process(_delta: float) -> void:
	if not Net.active or not is_instance_valid(_me) or not _me.is_inside_tree():
		return
	_tick += 1
	if _tick % EVERY == 0:
		_report()
	if _tick % 30 == 0:
		_share_role()
		if not Net.guest:
			_watch_for_the_end()


func _report() -> void:
	var p := _me
	var hidden := p.is_hidden()
	var flags := int(p.is_sprinting) | int(p.is_aiming) << 1 | int(p.crouching) << 2 | int(p.grounded()) << 3 | int(p.on_vehicle) << 4 \
			| int(hidden) << 5 | int(p.flashlight.on) << 6 | int(p.weapons.combat_timer > 0.0 or p.builder.is_active()) << 7 | int(p.health.is_dead()) << 8
	_state.rpc(p.global_position, p.velocity, p.model.rotation.y, Vector2(p.camera_rig.yaw, p.camera_rig.pitch), flags,
			p.health.health / p.health.max_health, p.weapons.held_item().id if p.weapons.held_item() else &"")


@rpc("any_peer", "unreliable_ordered", "call_remote", 1)
func _state(at: Vector3, speed: Vector3, facing: float, look: Vector2, flags: int, life: float, held: StringName) -> void:
	var mate := _sender()
	if mate:
		mate.hear(at, speed, facing, look, flags, life)
		mate.weapons.show_held(held)


func _sender() -> Teammate:
	var mate: Variant = mates.get(multiplayer.get_remote_sender_id())
	return mate if is_instance_valid(mate) else null


# ---------------------------------------------------------------- perks

func _share_role() -> void:
	var role := _me.role
	if role.data == null:
		return
	var ammo := AmmoLuck.carried(_me.inventory)
	var now := hash([role.data.id, role.owned, role.legends, role.level, _me.boons.owned, ammo])
	if now != _role_sent:
		_role_sent = now
		_perks.rpc(role.data.id, role.owned + role.legends, _me.boons.owned, ammo)


@rpc("any_peer", "reliable")
func _perks(who: StringName, owned: Array, finds: Dictionary, ammo: Array) -> void:
	var mate := _sender()
	var data := CharacterData.find(who)
	if mate and data:
		mate.become(data, owned, finds)
		mate.ammo.assign(ammo)


# ---------------------------------------------------------------- what they do with their hands

@rpc("any_peer", "reliable")
func _clip(id: StringName, length: float, loading: bool) -> void:
	var mate := _sender()
	if mate and WeaponClips.GUN.has(id):
		mate.weapons.show_clip(id, length, loading)


@rpc("any_peer", "reliable")
func _swing(id: StringName) -> void:
	var mate := _sender()
	if mate and WeaponClips.SWINGS.has(id):
		mate.weapons.show_swing(id)


@rpc("any_peer", "reliable")
func _point(at: Vector3, what: String) -> void:
	if is_instance_valid(_me) and at.is_finite():
		Pointer.show_mark(_me, multiplayer.get_remote_sender_id(), at, what.left(40))


## Hands on one of the dead, or off it again.
@rpc("any_peer", "reliable")
func _hold(how: int, index: int, seconds: float, blade: StringName) -> void:
	var mate := _sender()
	var z := Net.horde.zombie(index)
	if mate == null:
		return
	mate.held = how == SurvivorModel.Hold.FEND
	if how == SurvivorModel.Hold.NONE or z == null:
		mate.model.let_go()
		mate.weapons.redraw()
	else:
		mate.model.take_hold(how, z, clampf(seconds, 0.2, 30.0), Items.get_item(blade).weapon if Items.has(blade) else null)


@rpc("any_peer", "reliable")
func _push_off() -> void:
	var mate := _sender()
	if mate:
		mate.push_off.start()


@rpc("any_peer", "unreliable", "call_remote", 2)
func _shot(ends: PackedVector3Array) -> void:
	var mate := _sender()
	if mate:
		_as_ghost(mate, func() -> void: mate.weapons.show_shot(ends))


@rpc("any_peer", "reliable")
func _throw(item: StringName, from: Vector3, speed: Vector3) -> void:
	var mate := _sender()
	if mate and Items.has(item) and Items.get_item(item).thrown:
		_as_ghost(mate, func() -> void:
			mate.threw(Items.get_item(item))
			ThrownBomb.throw(mate.get_parent(), Items.get_item(item), from, speed))


## The same skill once more from the friend's body, for show: nobody gets hurt or healed by it here.
@rpc("any_peer", "reliable")
func _skill(index: int, lasts: float, view: Transform3D, at: Vector3) -> void:
	var mate := _sender()
	if mate == null or mate.role.data == null or index < 0 or index >= mate.role.skills.size():
		return
	mate.aim_from(view, at)
	_as_ghost(mate, func() -> void: mate.role.show_skill(index, lasts))


@rpc("any_peer", "reliable")
func _skill_over(index: int) -> void:
	var mate := _sender()
	if mate:
		_as_ghost(mate, func() -> void: mate.role.show_skill_over(index))


## The own character said something out loud.
func said(line: String) -> void:
	if Net.active:
		_said.rpc(line)


@rpc("any_peer", "reliable")
func _said(line: String) -> void:
	var mate := _sender()
	if mate and mate.role.data:
		mate.speak(line, mate.role.data.looks.words.clip(line) if mate.role.data.looks.words else null)


## Whether a friend close enough to be heard is talking.
func is_talking() -> bool:
	return mates.values().any(func(m: Variant) -> bool: return is_instance_valid(m) and m.is_talking())


func _as_ghost(mate: Teammate, what: Callable) -> void:
	var before := Net.ghost
	Net.ghost = true
	Net.ghost_at = mate.global_position + Vector3.UP
	what.call()
	Net.ghost = before


# ---------------------------------------------------------------- pain

## A friend's body was hit here. On the host that is real; anywhere else it only looks like it.
func pass_on_blow(mate: Teammate, info: DamageInfo) -> float:
	if Net.guest or Net.ghost or mate.downed:
		return 0.0
	var z := info.source as Zombie
	_blow.rpc_id(mate.peer, info.amount, info.type, info.position, info.direction, z.index if z else -1)
	mate.model.flinch(info.direction, clampf(info.amount / 18.0, 0.4, 1.5))
	return info.amount


@rpc("authority", "reliable")
func _blow(amount: float, type: DamageInfo.Type, at: Vector3, direction: Vector3, from: int) -> void:
	if is_instance_valid(_me):
		_me.health.take_damage(DamageInfo.create(amount, type, at, direction, Net.horde.zombie(from)))


func pass_on_shove(mate: Teammate, speed: Vector3) -> void:
	if not Net.guest and not Net.ghost and not mate.downed:
		_shove.rpc_id(mate.peer, speed)


@rpc("authority", "reliable")
func _shove(speed: Vector3) -> void:
	if is_instance_valid(_me):
		_me.shove(speed)


func pass_on_pull(mate: Teammate, to: Vector3) -> void:
	if not Net.guest and not Net.ghost and not mate.downed:
		_pull.rpc_id(mate.peer, to)


@rpc("authority", "reliable")
func _pull(to: Vector3) -> void:
	if is_instance_valid(_me):
		_me.pull_down(to)


# ---------------------------------------------------------------- down and up again

func revive(mate: Teammate) -> void:
	_lift.rpc_id(mate.peer)
	_me.role.add_xp(Lifeline.HELP_XP)
	Events.notice.emit("You got %s back up" % Net.name_of(mate.peer), Events.NOTICE_ITEM)


@rpc("any_peer", "reliable")
func _lift() -> void:
	if lifeline and lifeline.is_down():
		lifeline.rise(Lifeline.HELPED)
		Events.notice.emit("%s got you back up" % Net.name_of(multiplayer.get_remote_sender_id()), Events.NOTICE_ITEM)


## Nobody left on their feet: that's it for everybody.
func _watch_for_the_end() -> void:
	if _wiped or not GameState.running or _me.role.data == null:
		return
	if not Party.all(get_tree()).any(func(p: Player) -> bool: return not p.health.is_dead()):
		_wiped = true
		_the_end.rpc()
		_the_end()


@rpc("authority", "reliable")
func _the_end() -> void:
	if GameState.running:
		Events.player_died.emit()
