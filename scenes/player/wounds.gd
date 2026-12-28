## What a zombie leaves behind besides pain: a wound that bleeds until somebody ties it off, and the
## infection. It creeps up, faster once it is bad, and at the end of it the player gets up again as one of
## them. Only medicine pushes it back. The body gets over a small one by itself if it is fed, but never over a bite.
class_name Wounds
extends Node

signal changed

enum Stage { CLEAN, BITTEN, FEVER, SICK, TURNING }

const BLOOD := 0.7                    ## health per second while bleeding
const SMELL := 11.0                   ## metres at which they smell it
const SMELL_EVERY := 5.0
const SCRATCH_BLEEDS := 0.4          ## chance that a blow opens a wound
const SCRATCH := 3.0                  ## infection from a blow that breaks the skin
const BITE := 40.0
const CREEP := 0.03                   ## infection per second at the start
const CREEP_LATE := 0.08              ## and with a fever: about twelve minutes from a bite to the end
const SMALL := 10.0                   ## a scratch or a bad sip: whoever is fed and has drunk gets over it
const FIGHTS := 0.02                  ## per second: some three minutes for one of those
const LEVELS: Array[float] = [0.0, 0.01, 25.0, 55.0, 80.0]
const NAMES: Array[String] = ["", "INFECTED", "FEVER", "SICK", "TURNING"]
const WORDS: Array[String] = ["", "It got into the wound. You are infected.", "You are burning up. Find medicine.",
		"Your hands shake. You cough, and they can hear it.", "You keep forgetting words. There isn't much time."]
const SICK_COSTS := -15.0             ## of the most health there can be
const TURNING_COSTS := -35.0
const COUGH := preload("res://assets/audio/generated/cough.wav")

const HEALS := 200.0                  ## seconds until a wound that was seen to is gone, twice that for one that wasn't
const PARTS: Array[StringName] = [&"head", &"chest", &"left arm", &"right arm", &"left leg", &"right leg"]
const MOST := 8

var bleeding := false
## What has happened to the body, for the health screen: {part, what, tended, age}.
var marks: Array[Dictionary] = []
var infection := 0.0

var _smell := 0.0
var _cough := 20.0
var _stage := Stage.CLEAN

@onready var _player := get_parent() as Player


func _ready() -> void:
	if _player is Teammate:
		set_physics_process(false)
		return
	(func() -> void: _player.health.damaged.connect(_on_damaged)).call_deferred()


func stage() -> Stage:
	var s := Stage.CLEAN
	for i in range(1, LEVELS.size()):
		if infection >= LEVELS[i]:
			s = i as Stage
	return s


## Little enough of it, and enough in the stomach.
func fights() -> bool:
	return infection > 0.0 and infection < SMALL and minf(_player.needs.food, _player.needs.water) > PlayerNeeds.LOW \
			and not marks.any(func(m: Dictionary) -> bool: return m.what == "Bite")


func stage_name() -> String:
	return NAMES[stage()]


func _on_damaged(info: DamageInfo) -> void:
	if info.amount <= 0.0:
		return
	match info.type:
		DamageInfo.Type.FIRE:
			mark("Burn", PARTS.slice(1))
		DamageInfo.Type.EXPLOSION:
			mark("Splinters", PARTS)
		DamageInfo.Type.ENVIRONMENT:
			mark("Bruises", PARTS)
		DamageInfo.Type.MELEE:
			mark("Sprain, from a fall", PARTS.slice(4))
	if info.type != DamageInfo.Type.ZOMBIE:
		return
	if info.amount >= Struggle.DEADLY:
		return
	mark("Claw marks", PARTS)
	if randf() < SCRATCH_BLEEDS * _player.role.mult(&"bleed_chance"):
		bleed()
		infect(SCRATCH)


func mark(what: String, where: Array[StringName]) -> void:
	var part: StringName = where.pick_random()
	for m in marks:
		if m.what == what and (m.part == part or what == "Burn"):      # the same again
			m.age = 0.0
			m.tended = false
			return
	marks.append({"part": part, "what": what, "tended": false, "age": 0.0})
	if marks.size() > MOST:
		marks.pop_front()
	changed.emit()


func bleed() -> void:
	if bleeding:
		return
	bleeding = true
	_smell = 1.0
	Events.notice.emit("You are bleeding. They can smell it", Events.NOTICE_WARN)
	changed.emit()


func infect(amount: float) -> void:
	infection = clampf(infection + amount * _player.role.mult(&"infection"), 0.0, 100.0)
	_check()


func bandage() -> void:
	bleeding = false
	for m in marks:
		m.tended = true
	changed.emit()


func treat(amount: float) -> void:
	infection = maxf(infection - amount, 0.0)
	_check()


## Things that happen to the body with it, see PlayerRole.
func modifiers() -> Dictionary:
	match stage():
		Stage.FEVER:
			return {&"stamina_regen": -0.15, &"hunger": 0.25}
		Stage.SICK:
			return {&"stamina_regen": -0.3, &"hunger": 0.4, &"spread": 0.3, &"max_health": SICK_COSTS}
		Stage.TURNING:
			return {&"stamina_regen": -0.45, &"hunger": 0.5, &"spread": 0.6, &"max_health": TURNING_COSTS, &"move_speed": -0.08}
	return {}


func _check() -> void:
	var now := stage()
	if now != _stage:
		if now > _stage:
			Events.notice.emit(WORDS[now], Events.NOTICE_WARN)
		_stage = now
		_player.role.refresh()
	changed.emit()
	if infection >= 100.0 and not _player.health.is_dead():
		_turn()


## The end. Whoever is still around has to deal with what gets up.
func _turn() -> void:
	Events.notice.emit("You are one of them now", HudDraw.RED)
	infection = LEVELS[Stage.SICK]              # for whoever is brought back by friends
	var manager := get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	if manager and not Net.guest:
		manager.spawn(preload("res://resources/zombies/fresh.tres"), _player.global_position + _player.model.global_basis.z, true)
	_player.health.take_damage(DamageInfo.create(9999.0, DamageInfo.Type.STARVATION, _player.global_position, Vector3.DOWN, null).because("The infection took you"))


func _physics_process(delta: float) -> void:
	if _player.health.is_dead() or _player.role.data == null or not GameState.running:
		return
	for m in marks:
		m.age += delta * (2.0 if m.tended else 1.0)
	marks = marks.filter(func(m: Dictionary) -> bool: return infection > 0.0 if m.what == "Bite" else m.age < HEALS * 2.0)
	if bleeding:
		_player.health.take_damage(DamageInfo.create(BLOOD * delta, DamageInfo.Type.STARVATION, _player.global_position, Vector3.DOWN, null).because("You bled out"))
		_smell -= delta
		if _smell <= 0.0:
			_smell = SMELL_EVERY
			Events.noise_emitted.emit(_player.global_position, SMELL, _player)
	if fights():
		infection = maxf(infection - FIGHTS * delta, 0.0)
		if infection <= 0.0:
			Events.notice.emit("You are over it", Events.NOTICE_INFO)
			_check()
	elif infection > 0.0:
		infection = minf(infection + (CREEP_LATE if infection > LEVELS[Stage.FEVER] else CREEP) * _player.role.mult(&"infection") * delta, 100.0)
		if Engine.get_physics_frames() % 20 == 0:
			_check()
	if stage() >= Stage.SICK:
		_cough -= delta
		if _cough <= 0.0:
			_cough = randf_range(25.0, 50.0)
			AudioManager.play_3d(COUGH, _player.global_position + Vector3.UP * 1.5, -3.0, 0.08, 6.0, 30.0)
			Events.noise_emitted.emit(_player.global_position, 9.0, _player)


## A night with it in the blood.
func sleep() -> void:
	if infection > 0.0:
		infect(7.0)


func save_state() -> Dictionary:
	return {"bleeding": bleeding, "infection": infection, "marks": marks.duplicate(true)}


func load_state(s: Dictionary) -> void:
	bleeding = s.get("bleeding", false)
	infection = s.get("infection", 0.0)
	marks.assign(s.get("marks", []))
	_stage = stage()
	_player.role.refresh()
	changed.emit()
