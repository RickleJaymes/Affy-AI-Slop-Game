## What people take from it: lessons and scars collected in this run, and the hand of three offered after
## certain steps of the campaign.
## Their numbers join the perks in PlayerRole.
class_name RunBoons
extends Node

signal changed

const HAND := 3
## Steps after which there is something to take.
const AFTER: Array[StringName] = [&"yard", &"clinic", &"strip", &"power", &"pharmacy", &"rest", &"home", &"fort", &"mill"]
const WEIGHTS: Array[float] = [60.0, 30.0, 7.0]
const TAKE_SOUND := preload("res://assets/audio/generated/reward.wav")

var owned := {}                      ## id -> how many
var hand: Array[BoonData] = []       ## what can be picked right now
var pending: Array[int] = []         ## lessons whose pick is still open; negative = from a boss
var rerolled := false
var luck := 0                        ## lessons so far: better ones later on

var _rewarded := 0                   # last one that was paid out

@onready var _player := get_parent() as Player


func _ready() -> void:
	if _player is Teammate:
		return
	Events.zombie_killed.connect(func(z: ZombieData, _head: bool, _pos: Vector3) -> void:
		if z.boss and _player.role.data:
			pending.append(-1)
			_deal())


## How many there have been, that far into the campaign.
static func due(step: int) -> int:
	var n := 0
	for id in AFTER:
		n += int(ChapterData.ORDER.find(id) < step)
	return n


## One for this and for every one before it that wasn't paid out yet. Being down doesn't matter.
func learn(night: int) -> void:
	if night <= _rewarded or _player.role.data == null:
		return
	for missed in range(_rewarded + 1, night + 1):       # whoever joins later isn't left behind
		pending.append(missed)
	_rewarded = night
	luck = night
	_deal()


## Small goals pay in these too.
func earn() -> void:
	pending.append(1)
	_deal()


func _deal() -> void:
	if hand.is_empty() and not pending.is_empty():
		rerolled = false
		hand = draw(pending[0] < 0)


## Three different boons that still have room. Bosses drop nothing common.
func draw(from_boss := false) -> Array[BoonData]:
	var pool := BoonData.all().filter(func(b: BoonData) -> bool: return owned.get(b.id, 0) < b.stacks)
	var result: Array[BoonData] = []
	while result.size() < HAND and not pool.is_empty():
		var total := 0.0
		for b: BoonData in pool:
			total += _weight(b, from_boss)
		var roll := randf() * total
		var pick: BoonData = pool[-1]
		for b: BoonData in pool:
			roll -= _weight(b, from_boss)
			if roll <= 0.0:
				pick = b
				break
		result.append(pick)
		pool.erase(pick)
	return result


func _weight(b: BoonData, from_boss: bool) -> float:
	var w := WEIGHTS[b.rarity]
	match b.rarity:
		BoonData.Rarity.COMMON:
			w *= 0.001 if from_boss else 1.0
		BoonData.Rarity.RARE:
			w *= 1.0 + luck * 0.08
		BoonData.Rarity.EPIC:
			w *= 1.0 + luck * 0.25 + (4.0 if from_boss else 0.0)
	return w / (1.0 + 0.4 * owned.get(b.id, 0))


## Three new ones instead, once per hand.
func reroll() -> bool:
	if rerolled or hand.is_empty():
		return false
	var fresh := draw(pending[0] < 0)
	hand = fresh
	rerolled = true
	changed.emit()
	return true


func take(index: int) -> bool:
	if index < 0 or index >= hand.size():
		return false
	var b := hand[index]
	hand.clear()
	pending.pop_front()
	add(b)
	AudioManager.play_2d(TAKE_SOUND, -5.0, 0.0)
	_deal()
	return true


func add(b: BoonData) -> void:
	owned[b.id] = int(owned.get(b.id, 0)) + 1
	for id: StringName in b.gifts:
		var stack := Items.stack(id, b.gifts[id])
		_player.pick_up(stack)
		if stack.count > 0:              # what doesn't fit lies at the player's feet
			Net.loot.drop(stack, _player.global_position + Vector3.UP * 0.6)
	changed.emit()


## Uses one up (a spare life).
func spend(id: StringName) -> void:
	owned[id] = int(owned.get(id, 0)) - 1
	if owned[id] <= 0:
		owned.erase(id)
	changed.emit()


## In the order they were found.
func list() -> Array[BoonData]:
	var result: Array[BoonData] = []
	for id: StringName in owned:
		var b := BoonData.find(id)
		if b:
			result.append(b)
	return result


func save_state() -> Dictionary:
	return {"owned": owned.duplicate(), "hand": hand.map(func(b: BoonData) -> StringName: return b.id), "pending": pending.duplicate(),
			"rerolled": rerolled, "luck": luck, "rewarded": _rewarded}


func load_state(s: Dictionary) -> void:
	owned = s.get("owned", {})
	hand.assign(s.get("hand", []).map(func(id: StringName) -> BoonData: return BoonData.find(id)).filter(func(b: BoonData) -> bool: return b != null))
	pending.assign(s.get("pending", []))
	rerolled = s.get("rerolled", false)
	luck = s.get("luck", 0)
	_rewarded = s.get("rewarded", 0)
	if hand.is_empty():
		_deal()
	changed.emit()
