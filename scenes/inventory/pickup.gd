## An item stack lying in the world: loose loot, zombie drops and things the player dropped.
class_name Pickup
extends Node3D

const PICKUP_SOUND := preload("res://assets/audio/generated/item_pickup.wav")

var stack: ItemStack
## Seconds until it disappears; 0 = never.
var lifetime := 0.0
## The same on every computer, see NetLoot: only one can have it.
var net_id := 0
## By the player at this computer, on purpose.
var put_down := false

var _interactable: Interactable

static var _glint_mesh: QuadMesh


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
	_interactable.focus_changed.connect(func(on: bool) -> void:
		if on:
			_update_prompt())
	_update_prompt()
	if lifetime > 0.0:
		get_tree().create_timer(lifetime, false, true).timeout.connect(queue_free)


func _on_interacted(player: Player) -> void:
	hand_to(player)


## With friends around the host decides who gets it.
func hand_to(player: Player) -> void:
	if net_id != 0 and Net.active:
		if player.inventory.room_for(stack) > 0:
			Net.loot.claim(self)
		else:
			player.pick_up(ItemStack.from_state(stack.save_state()))        # says what is wrong
		return
	take(player)


## What doesn't fit stays here.
func take(player: Player) -> void:
	if player.pick_up(stack) > 0:
		AudioManager.play_3d(PICKUP_SOUND, global_position, -6.0, 0.1, 4.0, 20.0)
	if stack.count <= 0:
		queue_free()
	elif net_id != 0 and Net.active:
		Net.loot.drop(stack, global_position + Vector3.UP * 0.2)
	else:
		_update_prompt()


func _update_prompt() -> void:
	var amount := " x%d" % stack.count if stack.count > 1 else ""
	var why := ""
	var me := Party.me(get_tree())
	if me and me.inventory.room_for(stack) <= 0:
		why = "  ·  too heavy" if me.inventory.weight_room(stack.item) <= 0 else "  ·  no room"
	_interactable.prompt = "Take %s%s%s" % [stack.item.display_name, amount, why]


func _build() -> void:
	if stack.item.is_weapon():
		var model := stack.item.weapon.model.instantiate() as Node3D
		model.position.y = 0.06
		model.rotation.z = PI * 0.5   # lies on its side
		add_child(model)
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = ItemModel.mesh(stack.item)
		mi.scale = Vector3.ONE * 1.35    # a little larger than life, so it can be spotted
		mi.visibility_range_end = 60.0
		add_child(mi)
	add_child(_glint())


## Faint glow around the item so small loot can be found in the grass.
static func _glint() -> MeshInstance3D:
	if _glint_mesh == null:
		_glint_mesh = Fx.soft_quad(0.7, BaseMaterial3D.BLEND_MODE_ADD, false)
		(_glint_mesh.material as StandardMaterial3D).albedo_color = Color(1.0, 0.72, 0.35, 0.16)
	var glint := MeshInstance3D.new()
	glint.mesh = _glint_mesh
	glint.position.y = 0.12
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glint.visibility_range_end = 22.0
	return glint
