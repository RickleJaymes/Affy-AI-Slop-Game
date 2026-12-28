## The streak of somebody nobody notices. A quiet kill, a place searched, whatever was after one shaken off: each adds
## one, and the longer it gets the more there is to lose. Being spotted only puts it at risk; get out of their sight
## and it goes on. The first blow ends it.
class_name Unseen
extends Node

signal changed(gained: bool)

const STEP := 0.1                     ## more experience for each
const MOST := 10                      ## that count for it
const FIND_EVERY := 5                 ## and every so many there is something extra
const SLIPPED := 2                    ## worth it for getting away
const LOOK_EVERY := 10                ## physics ticks
const CHASE := 1.5                    ## seconds they have to be after one before getting away means anything
const CALM := 2.0                     ## and that nobody is any more
const FINDS := {&"cloth": 3, &"tape": 1, &"scrap": 8, &"bandage": 1, &"alcohol": 1, &"nails": 6, &"pistol_ammo": 6, &"water": 1}
const SOUND := preload("res://assets/audio/generated/reward.wav")

var count := 0
var best := 0                         ## in this run
var hunted := false                   ## somebody is after the player right now

var _since := 0.0                     # they are, or aren't any more
var _chased := false
var _manager: ZombieManager

@onready var _player := get_parent() as Player


func _ready() -> void:
	if _player is Teammate:
		set_physics_process(false)
		return
	Events.quiet_kill.connect(add)
	Events.container_searched.connect(func() -> void:
		if not hunted:
			add())
	Events.player_damaged.connect(func(info: DamageInfo) -> void:
		if info.type in [DamageInfo.Type.MELEE, DamageInfo.Type.ZOMBIE]:
			lose())


func _physics_process(delta: float) -> void:
	_since += delta
	if Engine.get_physics_frames() % LOOK_EVERY != 0:
		return
	if _manager == null:
		_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
		return
	var now := _manager.danger_to(_player) >= 1.0
	if now != hunted:
		hunted = now
		_chased = _chased or (not now and _since > CHASE)
		_since = 0.0
		if now and count > 0:
			changed.emit(false)
	elif _chased and not hunted and _since > CALM:
		_chased = false
		if not _player.health.is_dead() and _manager.alive_zombies().any(func(z: Zombie) -> bool: return z.global_position.distance_to(_player.global_position) < 60.0):
			Events.slipped_away.emit()
			add(SLIPPED)


## What experience is worth right now.
func factor() -> float:
	return 1.0 + STEP * mini(count, MOST)


func add(steps := 1) -> void:
	if _player.health.is_dead():
		return
	var before := count
	count += steps
	if count > best:
		best = count
		Records.raise("best_unseen", best)
	@warning_ignore("integer_division")
	if count / FIND_EVERY > before / FIND_EVERY:
		_find()
	changed.emit(true)


func lose() -> void:
	_chased = false
	if count == 0:
		return
	var had := count
	count = 0
	changed.emit(false)
	if had >= 3:
		Events.notice.emit("%d unseen, and gone" % had, Events.NOTICE_WARN)


func _find() -> void:
	var id: StringName = FINDS.keys().pick_random()
	give(_player, id, FINDS[id])
	AudioManager.play_2d(SOUND, -14.0, 0.0)
	Events.notice.emit("With time to look around, one finds more", Events.NOTICE_ITEM)


## Into the backpack, or at the feet of whoever has no room.
static func give(who: Player, id: StringName, amount: int) -> void:
	var stack := Items.stack(id, amount)
	who.pick_up(stack)
	if stack.count > 0:
		Net.loot.drop(stack, who.global_position + Vector3.UP * 0.6)


func save_state() -> Dictionary:
	return {"count": count, "best": best}


func load_state(s: Dictionary) -> void:
	count = s.get("count", 0)
	best = s.get("best", 0)
	hunted = false
	_chased = false
