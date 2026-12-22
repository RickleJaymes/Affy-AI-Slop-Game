## Searchable container. Contents are rolled from its loot table the first time it is opened,
## and may be rolled again after a wave (see LootDirector). Look and size come from ContainerData.
## The origin sits on the floor and the front faces +Z.
class_name LootContainer
extends StaticBody3D

const OPEN_SOUND := preload("res://assets/audio/generated/container_open.wav")

@export var data: ContainerData

var inventory: Inventory
var searched := false

var _interactable: Interactable
var _hinge: Node3D
var _is_open := false


func _ready() -> void:
	collision_layer = Layers.WORLD
	collision_mask = 0
	set_meta(&"surface", data.surface)
	add_to_group("loot_container")
	inventory = Inventory.new(data.slots)
	inventory.changed.connect(_update_prompt)
	_build()
	_interactable = Interactable.create(data.size + Vector3.ONE * 0.15, Vector3.UP * data.size.y * 0.5, "", self)
	_interactable.interacted.connect(_on_interacted)
	add_child(_interactable)
	_update_prompt()


## Called when the player leaves the container screen.
func close() -> void:
	_is_open = false
	_swing(0.0)


## Fills an already searched, emptied container again. Leaves anything the player stored alone.
func try_restock() -> bool:
	if not searched or _is_open or not inventory.is_empty() or randf() > data.restock_chance:
		return false
	searched = false
	_update_prompt()
	return true


func _on_interacted(_player: Player) -> void:
	_is_open = true
	if not searched:
		searched = true
		for stack in data.loot.roll():
			inventory.add(stack)
	_update_prompt()
	_swing(-1.25 if data.top_lid else -1.9)
	AudioManager.play_3d(OPEN_SOUND, global_position, -4.0, 0.08, 5.0, 30.0)
	Events.container_opened.emit(self)


func _update_prompt() -> void:
	if _interactable == null:
		return
	_interactable.hold_time = 0.0 if searched else data.search_time
	if not searched:
		_interactable.prompt = "Search " + data.display_name
	else:
		_interactable.prompt = "Open %s%s" % [data.display_name, " (empty)" if inventory.is_empty() else ""]


func _swing(angle: float) -> void:
	var axis := "rotation:x" if data.top_lid else "rotation:y"
	create_tween().tween_property(_hinge, axis, angle, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- looks

func _build() -> void:
	var s := data.size
	var paint := _mat(data.color)
	var trim := _mat(data.accent)
	var shape := BoxShape3D.new()
	shape.size = s
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = s.y * 0.5
	add_child(cs)
	_hinge = Node3D.new()
	add_child(_hinge)
	var dark := _mat(Color(0.03, 0.03, 0.03))
	if data.top_lid:
		var lid_h := minf(s.y * 0.22, 0.16)
		_part(self, Vector3(s.x, s.y - lid_h, s.z), Vector3(0, (s.y - lid_h) * 0.5, 0), paint)
		_part(self, Vector3(s.x - 0.08, 0.01, s.z - 0.08), Vector3(0, s.y - lid_h + 0.004, 0), dark)
		_hinge.position = Vector3(0, s.y - lid_h, -s.z * 0.5)
		_part(_hinge, Vector3(s.x + 0.03, lid_h, s.z + 0.03), Vector3(0, lid_h * 0.5 + 0.01, s.z * 0.5), trim)
		_part(self, Vector3(s.x * 0.16, 0.06, 0.03), Vector3(0, s.y * 0.6, s.z * 0.5 + 0.01), trim)
	else:
		var thick := 0.05
		_part(self, Vector3(s.x, s.y, s.z - thick), Vector3(0, s.y * 0.5, -thick * 0.5), paint)
		_part(self, Vector3(s.x - 0.1, s.y - 0.1, 0.01), Vector3(0, s.y * 0.5, s.z * 0.5 - thick), dark)
		_hinge.position = Vector3(-s.x * 0.5, 0, s.z * 0.5 - thick)
		_part(_hinge, Vector3(s.x - 0.02, s.y - 0.06, thick), Vector3(s.x * 0.5, s.y * 0.5, thick * 0.5 + 0.005), paint)
		_part(_hinge, Vector3(0.04, minf(s.y * 0.25, 0.3), 0.05), Vector3(s.x * 0.88, s.y * 0.55, thick + 0.03), trim)


func _part(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.visibility_range_end = 70.0
	parent.add_child(mi)


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = data.metallic
	m.roughness = 0.65
	return m
