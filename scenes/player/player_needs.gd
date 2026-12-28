## Hunger and thirst: every can counts.
## Low water slows stamina recovery, an empty meter slowly hurts, and being well fed heals.
class_name PlayerNeeds
extends Node

const TICK := 0.5
const LOW := 25.0

@export var food_minutes := 38.0        ## full to empty
@export var water_minutes := 27.0
@export var sprint_multiplier := 1.6    ## sprinting burns through both faster
@export var starve_damage := 0.5        ## health per second for each empty meter

var food := 62.0
var water := 55.0
var _timer := 0.0

@onready var _player := get_parent() as Player


func _ready() -> void:
	if not _player is Teammate:
		_emit.call_deferred()


func _physics_process(delta: float) -> void:
	_timer += delta
	if _timer < TICK:
		return
	_timer -= TICK
	if _player.health.is_dead() or not GameState.running:       # else a long pause is caught up on in one go
		return
	var effort := sprint_multiplier if _player.is_sprinting else 1.0
	effort *= _player.role.mult(&"hunger")
	var food_before := food
	var water_before := water
	food = maxf(food - 100.0 / (food_minutes * 60.0) * TICK * effort, 0.0)
	water = maxf(water - 100.0 / (water_minutes * 60.0) * TICK * effort, 0.0)
	if food_before >= LOW and food < LOW:
		Events.notice.emit("You are getting hungry", Events.NOTICE_WARN)
	if water_before >= LOW and water < LOW:
		Events.notice.emit("You are getting thirsty", Events.NOTICE_WARN)
	if food_before > 0.0 and food <= 0.0:
		Events.notice.emit("You are starving. Eat something", HudDraw.RED)
	if water_before > 0.0 and water <= 0.0:
		Events.notice.emit("You are dying of thirst. Drink something", HudDraw.RED)
	_player.stats.regen_multiplier = 0.5 if water < LOW else 1.0
	var empty := int(food <= 0.0) + int(water <= 0.0)
	if empty > 0:
		_player.health.take_damage(DamageInfo.create(starve_damage * empty * TICK,
				DamageInfo.Type.STARVATION, _player.global_position, Vector3.DOWN, null).because("You died of thirst" if water <= 0.0 else "You starved"))
	_emit()


func is_well_fed() -> bool:
	return food > 50.0 and water > 50.0 and not _player.wounds.bleeding and _player.wounds.stage() < Wounds.Stage.FEVER


func add_food(amount: float) -> void:
	food = clampf(food + amount, 0.0, 100.0)
	_emit()


func add_water(amount: float) -> void:
	water = clampf(water + amount, 0.0, 100.0)
	_emit()


func _emit() -> void:
	Events.player_needs_changed.emit(food, water)
