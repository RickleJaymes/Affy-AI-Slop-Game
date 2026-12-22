## Damageable region (head, torso, limb) that forwards hits to a HealthComponent.
## Lives on physics layer 5 "Hitbox" so weapons can hit precise regions while movement
## uses a simpler body collider.
class_name Hitbox
extends Area3D

@export var health: HealthComponent
@export var damage_multiplier := 1.0
@export var is_head := false
## Surface type for impact effects: "flesh", "wood", "metal".
@export var surface := &"flesh"


func _ready() -> void:
	collision_layer = Layers.HITBOX
	collision_mask = 0
	monitoring = false
	monitorable = false


## Turns the region off (corpses, pooled zombies) so it neither blocks nor takes shots.
func set_active(active: bool) -> void:
	collision_layer = Layers.HITBOX if active else 0


## Returns damage dealt (0 if the owner is already dead).
func receive_hit(info: DamageInfo, headshot_multiplier: float) -> float:
	if health == null:
		return 0.0
	info.is_headshot = is_head
	info.amount *= headshot_multiplier if is_head else damage_multiplier
	return health.take_damage(info)
