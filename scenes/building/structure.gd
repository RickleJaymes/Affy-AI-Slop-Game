## Something the player built: takes damage from zombies, can be repaired and dismantled.
## Doors and spike traps extend this. The origin sits on the ground, centered.
class_name Structure
extends StaticBody3D

const HIT_SOUNDS := {
	&"wood": preload("res://assets/audio/generated/structure_hit_wood.wav"),
	&"metal": preload("res://assets/audio/generated/structure_hit_metal.wav"),
}
const BREAK_SOUND := preload("res://assets/audio/generated/structure_break.wav")
const PLACE_SOUND := preload("res://assets/audio/generated/build_place.wav")

var data: StructureData
var health := HealthComponent.new()
var model: StructureModel
var net_id := 0              ## the same on every computer, 0 = only here so far (see NetTown)
var made_by := 1             ## peer who put it up

var _interactable: Interactable
var _repair_cost := 0        # what one repair takes, less for some characters
var _shape := CollisionShape3D.new()


## Makes the right kind of structure for `data` and adds it to the world.
static func spawn(parent: Node, p_data: StructureData, xform: Transform3D) -> Structure:
	var s: Structure
	match p_data.kind:
		StructureData.Kind.DOOR:
			s = DoorStructure.new()
		StructureData.Kind.SPIKES:
			s = SpikeStructure.new()
		StructureData.Kind.TURRET:
			s = TurretStructure.new()
		StructureData.Kind.GENERATOR:
			s = GeneratorStructure.new()
		StructureData.Kind.FLOODLIGHT, StructureData.Kind.FENCE:
			s = PoweredStructure.new()
		StructureData.Kind.CHEST:
			s = ChestStructure.new()
		StructureData.Kind.FIRE, StructureData.Kind.BENCH:
			s = StationStructure.new()
		StructureData.Kind.CANS:
			s = NoiseTrap.new()
		_:
			s = Structure.new()
	s.data = p_data
	s.transform = xform
	parent.add_child(s)
	return s


func _ready() -> void:
	collision_layer = Layers.STRUCTURE
	collision_mask = 0
	set_meta(&"surface", data.surface)
	add_to_group("structure")
	health.max_health = data.max_health
	if Net.guest:
		health.relay = func(info: DamageInfo) -> float:
			Net.town.ask(self, &"hurt", info.amount)
			return 0.0
		health.relay_heal = func(amount: float) -> void: Net.town.ask(self, &"mend", amount / health.max_health)
	_repair_cost = data.repair_amount
	add_child(health)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	health.health_changed.connect(func(_c: float, _m: float) -> void: _on_health_changed())
	if data.kind == StructureData.Kind.STAIRS:
		_shape.shape = Platforms.ramp(data.size)
	else:
		var box := BoxShape3D.new()
		box.size = data.size
		_shape.shape = box
		_shape.position.y = data.size.y * 0.5
	add_child(_shape)
	model = StructureModel.create(data)
	add_child(model)
	_interactable = Interactable.create(data.size + Vector3.ONE * 0.2, Vector3.UP * minf(data.size.y * 0.5, 1.2), "", self)
	_interactable.exact = data.kind == StructureData.Kind.FLOOR
	add_child(_interactable)
	_update_options()


## Applies what the builder is good at does for buildings.
func strengthen(role: PlayerRole) -> void:
	health.max_health = data.max_health * role.mult(&"structure_health")
	_repair_cost = maxi(1, roundi(data.repair_amount * role.mult(&"repair_cost")))
	health.reset()


func health_ratio() -> float:
	return health.health / health.max_health


## Restores part of the health for some material. Returns false if that isn't possible.
func repair(player: Player) -> bool:
	if health_ratio() >= 1.0:
		return false
	if player.inventory.count(data.repair_item) < _repair_cost:
		Events.notice.emit("Repairing needs %d %s" % [_repair_cost, Items.get_item(data.repair_item).display_name],
				Events.NOTICE_WARN)
		return false
	player.inventory.take(data.repair_item, _repair_cost)
	health.heal(health.max_health * data.repair_fraction)
	AudioManager.play_3d(PLACE_SOUND, global_position, -4.0, 0.1, 5.0, 30.0)
	return true


## Gives the kit back if it's nearly intact, otherwise part of the materials.
func dismantle(player: Player) -> void:
	var stacks: Array[ItemStack] = []
	if health_ratio() >= 0.9:
		stacks.append(Items.stack(data.id))
	else:
		for id: StringName in data.salvage:
			var amount := floori(data.salvage[id] * health_ratio())
			if amount > 0:
				stacks.append(Items.stack(id, amount))
	for stack in stacks:
		player.pick_up(stack)
		if stack.count > 0:
			Net.loot.drop(stack, player.global_position)
	AudioManager.play_3d(PLACE_SOUND, global_position, -4.0, 0.1, 5.0, 30.0, 0.8)
	if Net.guest:
		Net.town.ask(self, &"remove")
	take_away()


func _update_options() -> void:
	_interactable.extras.clear()
	if health_ratio() < 1.0:
		var material := Items.get_item(data.repair_item).display_name
		_interactable.add_option(&"repair", "Repair %s (%d%%)  ·  %d %s" % [data.display_name,
				ceili(health_ratio() * 100.0), _repair_cost, material], 0.7, repair, true)
	_interactable.add_option(&"dismantle", "Dismantle " + data.display_name, 1.0, dismantle)


func _on_health_changed() -> void:
	model.show_damage(health_ratio())
	_update_options()


func _on_damaged(info: DamageInfo) -> void:
	model.shake()
	AudioManager.play_3d(HIT_SOUNDS[data.surface], info.position, -3.0, 0.12, 6.0, 50.0)
	Fx.impact(info.position, -info.direction, data.surface, false)


func _on_died(_info: DamageInfo) -> void:
	Net.town.broke(self)
	fall_apart()


func fall_apart() -> void:
	AudioManager.play_3d(BREAK_SOUND, global_position, 0.0, 0.08, 9.0, 70.0)
	for i in 3:
		Fx.impact(global_position + Vector3.UP * data.size.y * (0.25 + i * 0.25), Vector3.UP, data.surface, false)
	Events.notice.emit(data.display_name + " destroyed", Events.NOTICE_WARN)
	take_away()


func take_away() -> void:
	remove_from_group("structure")
	collision_layer = 0
	Platforms.settle(get_tree(), global_position)
	queue_free()


func save_state() -> Dictionary:
	return {"id": data.id, "at": transform, "health": health_ratio()}


func load_state(s: Dictionary, role: PlayerRole) -> void:
	strengthen(role)
	health.health = health.max_health * s.health
	_on_health_changed()


# ---------------------------------------------------------------- with friends, see NetTown

## What everybody has to know about it.
func net_state() -> Dictionary:
	return {"id": data.id, "at": transform, "health": snappedf(health_ratio(), 0.01), "by": made_by}


## Guest: the host's word on how it is. `live` = it happens now, so it may be heard and seen.
func show_state(s: Dictionary, live: bool) -> void:
	var before := health_ratio()
	health.health = health.max_health * s.health
	if live and s.health < before - 0.004 and data.kind != StructureData.Kind.SPIKES:
		_on_damaged(DamageInfo.create(0.0, DamageInfo.Type.ENVIRONMENT, global_position + Vector3.UP * data.size.y * 0.6, Vector3.DOWN, null))
	_on_health_changed()


## Host: a guest did this to it.
func do_for_friend(what: StringName, amount: float) -> void:
	match what:
		&"hurt":
			health.take_damage(DamageInfo.create(amount, DamageInfo.Type.ENVIRONMENT, global_position + Vector3.UP, Vector3.DOWN, null))
		&"mend":
			health.heal(health.max_health * amount)
			AudioManager.play_3d(PLACE_SOUND, global_position, -4.0, 0.1, 5.0, 30.0)
		&"remove":
			take_away()
