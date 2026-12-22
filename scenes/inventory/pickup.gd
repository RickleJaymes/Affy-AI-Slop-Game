## An item stack lying in the world: loose loot, zombie drops and things the player dropped.
class_name Pickup
extends Node3D

const PICKUP_SOUND := preload("res://assets/audio/generated/item_pickup.wav")

var stack: ItemStack
## Seconds until it disappears; 0 = never.
var lifetime := 0.0

var _interactable: Interactable


## Puts `p_stack` on the ground below `pos`.
static func spawn(parent: Node3D, p_stack: ItemStack, pos: Vector3, p_lifetime := 0.0) -> Pickup:
	var p := Pickup.new()
	p.stack = p_stack
	p.lifetime = p_lifetime
	parent.add_child(p)
	var ray := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.6, pos + Vector3.DOWN * 6.0,
			Layers.WORLD | Layers.STRUCTURE)
	var hit := p.get_world_3d().direct_space_state.intersect_ray(ray)
	p.global_position = hit.position if hit else pos
	p.rotation.y = randf() * TAU
	p.reset_physics_interpolation()
	return p


func _ready() -> void:
	add_to_group("pickup")
	_build()
	_interactable = Interactable.create(Vector3(0.7, 0.5, 0.7), Vector3.UP * 0.2, "")
	_interactable.interacted.connect(_on_interacted)
	add_child(_interactable)
	_update_prompt()
	if lifetime > 0.0:
		get_tree().create_timer(lifetime, false, true).timeout.connect(queue_free)


func _on_interacted(player: Player) -> void:
	if player.pick_up(stack) > 0:
		AudioManager.play_3d(PICKUP_SOUND, global_position, -6.0, 0.1, 4.0, 20.0)
	if stack.count <= 0:
		queue_free()
	else:
		_update_prompt()


func _update_prompt() -> void:
	var amount := " x%d" % stack.count if stack.count > 1 else ""
	_interactable.prompt = "Take %s%s" % [stack.item.display_name, amount]


func _build() -> void:
	if stack.item.is_weapon():
		var model := stack.item.weapon.model.instantiate() as Node3D
		model.position.y = 0.06
		model.rotation.z = PI * 0.5   # lies on its side
		add_child(model)
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = stack.item.color
	mat.roughness = 0.6
	mat.emission_enabled = true       # faint glow so small loot is findable in grass
	mat.emission = stack.item.color
	mat.emission_energy_multiplier = 0.25
	var mi := MeshInstance3D.new()
	match stack.item.icon:
		ItemData.Icon.CAN, ItemData.Icon.BOTTLE:
			var tall := 0.26 if stack.item.icon == ItemData.Icon.BOTTLE else 0.14
			var m := CylinderMesh.new()
			m.top_radius = 0.03 if tall > 0.2 else 0.05
			m.bottom_radius = 0.05
			m.height = tall
			m.radial_segments = 10
			mi.mesh = m
			mi.position.y = tall * 0.5
		ItemData.Icon.WOOD:
			mi.mesh = _box(Vector3(0.9, 0.06, 0.16))
			mi.position.y = 0.04
			var second := MeshInstance3D.new()
			second.mesh = mi.mesh
			second.material_override = mat
			second.position = Vector3(0.05, 0.1, 0.04)
			second.rotation.y = 0.35
			add_child(second)
		ItemData.Icon.SCRAP:
			mi.mesh = _box(Vector3(0.34, 0.09, 0.24))
			mi.position.y = 0.06
			mi.rotation.z = 0.12
		_:
			mi.mesh = _box(Vector3(0.24, 0.13, 0.17))
			mi.position.y = 0.065
	mi.material_override = mat
	add_child(mi)


func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m
