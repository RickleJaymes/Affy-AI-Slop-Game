## The same zombies for everybody. The host's are real; it sends out where they are and what they do,
## and guests move theirs along (see ZombieEcho). Hits land at once on the shooter's screen, and are
## passed to the host, who has the last word.
class_name NetHorde
extends Node

const EVERY := 5                      ## physics ticks between two snapshots
const PER_PACKET := 90                ## zombies, so that it fits into one packet
const RECORD := 14                    ## bytes per zombie
const CLOSE := 90                     ## so many of the closest are in every snapshot, the others in every third
const STATES: Array[StringName] = [&"idle", &"wander", &"investigate", &"chase", &"attack", &"break", &"stagger", &"special", &"dead", &"brace", &"hacked", &"feed", &"held", &"grapple", &"reach"]
const CREDIT := 6.0                   ## seconds a hit counts for whoever made it, if fire does the rest

var _tick := 0
var _absent := {}                     # Zombie -> snapshots without it
var _manager: ZombieManager
var _noises := 0
var _round := 0                       # number of the snapshot; guests: of the latest
var _heard := {}                      # guests: index of a zombie -> number of the snapshot it was last in


func zombie(index: int) -> Zombie:
	var m := _horde()
	return m.pool()[index] if m and index >= 0 and index < m.pool().size() else null


func _horde() -> ZombieManager:
	if not is_instance_valid(_manager):
		_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	return _manager


func _physics_process(_delta: float) -> void:
	_noises = 0
	if not Net.active or Net.guest or multiplayer.get_peers().is_empty() or _horde() == null:
		return
	_tick += 1
	if _tick % EVERY == 0:
		_send_all()


# ---------------------------------------------------------------- snapshots

## Bytes at the start of a snapshot: its number, then who is around at all, one bit each.
static func _head(m: ZombieManager) -> int:
	return 2 + ((m.pool().size() + 7) >> 3)


## Packets overtake each other. By how many snapshots is `number` newer? 0 for one that comes too late.
static func newer(number: int, than: int) -> int:
	var by := wrapi(number - than, -32768, 32768)
	return by if by > 0 else 0 if by > -60 else 1          # far behind: another game


func _send_all() -> void:
	_round += 1
	var around := PackedByteArray()
	around.resize(_head(_horde()))
	around.encode_u16(0, _round & 65535)
	var records := PackedByteArray()
	for z in _horde().pool():
		if not z.is_alive():
			continue
		around[2 + (z.index >> 3)] |= 1 << (z.index & 7)
		if z.rank >= CLOSE and (z.index + _round) % 3 != 0:
			continue
		var at := records.size()
		records.resize(at + RECORD)
		records.encode_u16(at, z.index)
		records[at + 2] = z.generation & 255
		records[at + 3] = ZombieData.number_of(z.data)
		records[at + 4] = STATES.find(z.state_id) | (z.entries & 15) << 4
		records.encode_s16(at + 5, clampi(roundi(z.global_position.x * 100.0), -32768, 32767))
		records.encode_s16(at + 7, clampi(roundi(z.global_position.y * 100.0), -32768, 32767))
		records.encode_s16(at + 9, clampi(roundi(z.global_position.z * 100.0), -32768, 32767))
		records[at + 11] = roundi(wrapf(z.rotation.y, 0.0, TAU) / TAU * 255.0)
		records[at + 12] = clampi(ceili(z.health.health / z.health.max_health * 255.0), 1, 255)
		records[at + 13] = int(z.is_burning()) | int(z.is_frozen()) << 1 | int(z.hunting) << 2 | roundi(z.alarm * 31.0) << 3
	var step := PER_PACKET * RECORD
	for from in range(0, maxi(records.size(), 1), step):
		_snapshot.rpc(around + records.slice(from, from + step))


@rpc("authority", "unreliable", "call_remote", 3)
func _snapshot(data: PackedByteArray) -> void:
	var m := _horde()
	if m == null or data.size() < _head(m) or not m.is_inside_tree():
		return
	var number := data.decode_u16(0)
	for i in range(_head(m), data.size() - RECORD + 1, RECORD):
		var z := zombie(data.decode_u16(i))
		if z == null:
			continue
		var at := Vector3(data.decode_s16(i + 5), data.decode_s16(i + 7), data.decode_s16(i + 9)) * 0.01
		var kind := ZombieData.by_number(data[i + 3])
		if kind == null:
			continue
		var passed := newer(number, _heard.get(z.index, number - 1))
		if passed == 0:
			continue
		_heard[z.index] = number
		if not z.active or z.generation & 255 != data[i + 2]:
			if z.active:
				z.release()
			m.spawn_echo(z, kind, at, data[i + 2])
		ZombieEcho.hear(z, at, data[i + 11] / 255.0 * TAU, STATES[data[i + 4] & 15], data[i + 4] >> 4, data[i + 12] / 255.0, data[i + 13], passed * EVERY / float(Engine.physics_ticks_per_second))
	if number != _round and newer(number, _round) == 0:
		return
	_round = number
	# Somebody who was taken away without dying.
	for z in m.pool():
		if not z.active or z.state_id == &"dead" or data[2 + (z.index >> 3)] & 1 << (z.index & 7):
			_absent.erase(z)
			continue
		_absent[z] = _absent.get(z, 0) + 1
		if _absent[z] > 5:
			_absent.erase(z)
			z.release()


# ---------------------------------------------------------------- hits and other rudeness

## Guest: what the own player did to a zombie. Returns the damage it will most likely do.
func hit(z: Zombie, info: DamageInfo) -> float:
	_hit.rpc_id(1, z.index, z.generation, info.amount, info.type, info.position, info.direction, info.impulse, info.is_headshot)
	return minf(info.amount * z.armor_against(info), z.health.health)


@rpc("any_peer", "reliable")
func _hit(index: int, generation: int, amount: float, type: DamageInfo.Type, at: Vector3, direction: Vector3, impulse: float, headshot: bool) -> void:
	var z := zombie(index)
	if Net.guest or z == null or not z.is_alive() or z.generation & 255 != generation & 255:
		return
	var id := multiplayer.get_remote_sender_id()
	var info := DamageInfo.create(amount, type, at, direction, Net.crew.mates.get(id))
	info.impulse = impulse
	info.is_headshot = headshot
	z.note_hitter(id)
	z.health.take_damage(info)


## Guest: anything else done to a zombie, by name of the method.
func act(z: Zombie, what: StringName, args: Array) -> void:
	_act.rpc_id(1, z.index, z.generation, what, args)


@rpc("any_peer", "reliable")
func _act(index: int, generation: int, what: StringName, args: Array) -> void:
	var z := zombie(index)
	if Net.guest or z == null or not z.is_alive() or z.generation & 255 != generation & 255:
		return
	if what in [&"slow", &"lure", &"ignite", &"freeze", &"stagger", &"add_knockback", &"hack", &"seize", &"let_go", &"drag", &"witness"]:
		z.note_hitter(multiplayer.get_remote_sender_id())
		z.callv(what, args)


## Guest: a sound the host's zombies should know about.
func noise(at: Vector3, radius: float) -> void:
	_noises += 1
	if _noises <= 6:
		_noise.rpc_id(1, at, radius)


@rpc("any_peer", "unreliable", "call_remote", 2)
func _noise(at: Vector3, radius: float) -> void:
	if not Net.guest:
		Events.noise_emitted.emit(at, radius, Net.crew.mates.get(multiplayer.get_remote_sender_id()))


# ---------------------------------------------------------------- the end of one, and special tricks

func died(z: Zombie, killer: int) -> void:
	var b := z.last_blow
	_died.rpc(z.index, z.generation, z.global_position, b.amount, b.is_headshot, b.type, b.direction, b.impulse, b.position, killer)


@rpc("authority", "reliable")
func _died(index: int, generation: int, at: Vector3, amount: float, headshot: bool, type: DamageInfo.Type, direction: Vector3, impulse: float, spot: Vector3, killer: int) -> void:
	var z := zombie(index)
	if z == null or not z.active or z.generation & 255 != generation & 255:
		return
	var info := DamageInfo.create(amount, type, spot, direction, null)
	info.is_headshot = headshot
	info.impulse = impulse
	ZombieEcho.fall(z, info)
	z.confirmed = true
	Net.others_kill = killer != Net.my_id()
	Events.zombie_killed.emit(z.data, headshot, at)
	Net.others_kill = false


## A special infected does its trick, aimed at `target`.
func trick(z: Zombie, target: Vector3) -> void:
	if Net.active and not Net.guest:
		_trick.rpc(z.index, z.generation, target)


@rpc("authority", "reliable")
func _trick(index: int, generation: int, target: Vector3) -> void:
	var z := zombie(index)
	if z and z.active and z.generation & 255 == generation & 255:
		SpecialMoves.show(z, target)
