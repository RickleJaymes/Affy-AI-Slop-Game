## Generic health pool. Attach to anything that can be damaged (zombies, dummies, structures, player).
class_name HealthComponent
extends Node

signal damaged(info: DamageInfo)
signal healed(amount: float)
signal died(info: DamageInfo)
signal health_changed(current: float, maximum: float)

@export var max_health := 100.0
@export var invulnerable := false

var health := 0.0
## Share of incoming damage that gets through.
var damage_scale := 1.0
## Optional: called when a blow would kill, returns the health to go on with (0 = die).
var refuse_death := Callable()
## Optional: called with each hit, returns the share that gets through armour.
var filter := Callable()
## Set where somebody else's computer decides (see Net): called with each hit instead of taking it here,
## returns the damage it will probably do.
var relay := Callable()
var relay_heal := Callable()


func _ready() -> void:
	health = max_health


func is_dead() -> bool:
	return health <= 0.0


## Applies damage. Returns the damage actually dealt.
func take_damage(info: DamageInfo) -> float:
	if invulnerable or is_dead() or Net.ghost:
		return 0.0
	if relay.is_valid():
		return relay.call(info)
	if filter.is_valid():
		info.amount *= filter.call(info)
	var dealt := minf(info.amount * damage_scale, health)
	health -= dealt
	if health <= 0.0 and refuse_death.is_valid():
		health = refuse_death.call()
	damaged.emit(info)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		died.emit(info)
	return dealt


func heal(amount: float) -> void:
	if is_dead() or Net.ghost:
		return
	if relay_heal.is_valid():
		relay_heal.call(amount)
		return
	var before := health
	health = minf(health + amount, max_health)
	if health > before:
		healed.emit(health - before)
		health_changed.emit(health, max_health)


func reset() -> void:
	health = max_health
	health_changed.emit(health, max_health)
