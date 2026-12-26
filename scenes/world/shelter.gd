## A concrete room behind a steel door that the dead don't get through: a cot, a stove, a workbench. The
## only place to sleep. The walls come with the map (tools/town/quarantine.gd), this is what is in them.
class_name Shelter
extends Node3D

const GROUP := "shelters"
const HALF := Vector2(2.36, 1.86)
const DOOR := Vector3(-1.15, 0, 1.98)
const DOOR_SOUND := preload("res://assets/audio/generated/door.wav")
const HEAL := 45.0                    ## what a sleep gives and what it takes
const HUNGER := 14.0
const THIRST := 18.0
const HUNTED := 26.0                 ## nobody sleeps with one of them this close and awake

var index := 0
var is_open := false
var _hinge := Node3D.new()
var _door: StaticBody3D
var _use: Interactable


func _ready() -> void:
	add_to_group(GROUP)
	_make_door()
	_station(&"campfire", 1, Vector3(-1.95, 0, -1.4), 0.0)
	if index > 0:
		_station(&"toolbench" if index in [4, 6, 8] else &"workbench", 3 if index in [4, 6, 8] else 2, Vector3(1.95, 0, 0.55), -PI * 0.5)
	var cot := MeshKit.new()
	for x: float in [-0.38, 0.38]:
		cot.rod(Vector3(x, 0.42, -0.95), Vector3(x, 0.42, 0.95), 0.022, Color(0.3, 0.32, 0.3), 0.6, 0.5, 8)
		for z: float in [-0.9, 0.0, 0.9]:
			cot.rod(Vector3(x, 0.42, z), Vector3(x * 0.6, 0.0, z), 0.018, Color(0.3, 0.32, 0.3), 0.6, 0.5, 6)
	cot.block(Vector3(0.76, 0.03, 1.88), MeshKit.place(Vector3(0, 0.43, 0)), Color(0.17, 0.19, 0.13), 0.0, 0.95)
	cot.block(Vector3(0.8, 0.07, 1.15), MeshKit.place(Vector3(0.01, 0.47, 0.3), Vector3(0, 0.05, 0)), Color(0.2, 0.16, 0.15), 0.0, 0.95, 0.03)
	cot.block(Vector3(0.5, 0.1, 0.32), MeshKit.place(Vector3(0, 0.5, -0.72), Vector3(0, 0.1, 0)), Color(0.4, 0.38, 0.33), 0.0, 0.95, 0.04)
	var bed := cot.instance(self, Vector3(-0.35, 0, -1.25), 40.0)
	bed.rotation.y = PI * 0.5
	_block(Vector3(1.9, 0.45, 0.8), bed.position, &"wood")
	var sleep := Interactable.create(Vector3(1.9, 0.6, 0.9), bed.position + Vector3.UP * 0.4, "Sleep")
	sleep.hold_time = 1.0
	sleep.around_solid = true
	sleep.focus_changed.connect(func(_on: bool) -> void: sleep.prompt = _sleep_text())
	sleep.interacted.connect(func(_p: Player) -> void: lie_down())
	add_child(sleep)
	Events.wait_skipped.connect(_on_slept)
	_hang_lamp(Vector3(0.55, 1.95, 0.2))


func _station(look: StringName, level: int, at: Vector3, yaw: float) -> void:
	var data: StructureData = Items.get_item(look).structure
	var n := StructureModel.create(data)
	add_child(n)
	n.position = at
	n.rotation.y = yaw
	StationStructure.mark(n, level)
	if level == 1:                     # a pot stove rather than an open fire
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.5, 0.2)
		light.light_energy = 0.7
		light.omni_range = 3.0
		light.position.y = 0.5
		light.add_to_group(Exposure.LAMPS)
		n.add_child(light)
	else:
		_block(data.size, at, &"wood", yaw)


## A hurricane lamp from the ceiling. Somebody left it burning.
func _hang_lamp(at: Vector3) -> void:
	var k := MeshKit.new()
	k.rod(at + Vector3.UP * 0.17, at + Vector3.UP * 0.62, 0.005, Color(0.3, 0.3, 0.28), 0.6, 0.6, 5)
	k.rod(at - Vector3.UP * 0.12, at - Vector3.UP * 0.05, 0.07, Color(0.28, 0.1, 0.07), 0.5, 0.6, 12)
	k.rod(at + Vector3.UP * 0.11, at + Vector3.UP * 0.17, 0.055, Color(0.28, 0.1, 0.07), 0.5, 0.6, 12)
	for s: float in [-1.0, 1.0]:
		k.rod(at + Vector3(s * 0.075, -0.08, 0), at + Vector3(s * 0.06, 0.14, 0), 0.006, Color(0.3, 0.3, 0.28), 0.6, 0.6, 5)
	k.instance(self, Vector3.ZERO, 25.0)
	var flame := MeshInstance3D.new()
	var globe := CapsuleMesh.new()
	globe.radius = 0.045
	globe.height = 0.15
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.95, 0.62, 0.28)
	globe.material = glow
	flame.mesh = globe
	flame.position = at + Vector3.UP * 0.03
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.visibility_range_end = 25.0
	add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.72, 0.42)
	light.light_energy = 1.1
	light.omni_range = 5.0
	light.omni_attenuation = 0.8
	light.distance_fade_enabled = true
	light.distance_fade_begin = 22.0
	light.distance_fade_length = 6.0
	light.position = at - Vector3.UP * 0.05
	light.add_to_group(Exposure.LAMPS)
	add_child(light)


func _block(size: Vector3, at: Vector3, surface: StringName, yaw := 0.0) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.set_meta(&"surface", surface)
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = size.y * 0.5
	body.add_child(cs)
	body.position = at
	body.rotation.y = yaw
	add_child(body)


# ---------------------------------------------------------------- the door

func _make_door() -> void:
	var k := MeshKit.new()
	k.sheet(Vector3(1.06, 2.06, 0.05), MeshKit.place(Vector3(0.53, 1.05, 0)), Color(0.26, 0.29, 0.25))
	for y: float in [0.25, 1.05, 1.85]:
		k.block(Vector3(1.0, 0.09, 0.09), MeshKit.place(Vector3(0.53, y, 0)), Color(0.17, 0.18, 0.17), 0.7, 0.5)
	k.rod(Vector3(0.92, 1.0, -0.09), Vector3(0.92, 1.25, -0.09), 0.018, Color(0.5, 0.48, 0.42), 0.8, 0.4, 8)
	k.rod(Vector3(0.92, 1.0, 0.09), Vector3(0.92, 1.25, 0.09), 0.018, Color(0.5, 0.48, 0.42), 0.8, 0.4, 8)
	k.block(Vector3(0.3, 0.09, 0.012), MeshKit.place(Vector3(0.5, 1.6, 0.05)), Color(0.02, 0.02, 0.02), 0.2, 0.8, 0.001)
	k.instance(_hinge, Vector3.ZERO, 60.0)
	_hinge.position = DOOR + Vector3(-0.55, 0, 0)
	add_child(_hinge)
	_door = StaticBody3D.new()
	_door.collision_layer = Layers.WORLD
	_door.collision_mask = 0
	_door.set_meta(&"surface", &"metal")
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.1, 2.1, 0.14)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = DOOR + Vector3.UP * 1.05
	_door.add_child(cs)
	add_child(_door)
	_use = Interactable.create(Vector3(1.1, 2.1, 0.5), DOOR + Vector3.UP * 1.05, "Open the door")
	_use.around_solid = true
	_use.interacted.connect(func(_p: Player) -> void: Net.town.shelter_door(index, not is_open))
	add_child(_use)


func swing(open: bool, live := true) -> void:
	if open == is_open:
		return
	is_open = open
	_door.collision_layer = 0 if open else Layers.WORLD
	_use.prompt = "Shut the door" if open else "Open the door"
	if not live:
		_hinge.rotation.y = 1.9 if open else 0.0
		return
	create_tween().tween_property(_hinge, "rotation:y", 1.9 if open else 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	AudioManager.play_3d(DOOR_SOUND, _use.global_position, -3.0, 0.04, 5.0, 30.0)
	if not Net.guest:
		Events.noise_emitted.emit(global_position, 6.0, self)


# ---------------------------------------------------------------- sleep

func holds(at: Vector3) -> bool:
	var p := to_local(at)
	return absf(p.x) < HALF.x and absf(p.z) < HALF.y and p.y > -0.5 and p.y < 2.6


## The shelter this place is in, if any.
static func around(tree: SceneTree, at: Vector3) -> Shelter:
	for s: Shelter in tree.get_nodes_in_group(GROUP):
		if s.holds(at):
			return s
	return null


## Why nobody can sleep now. "" = they can.
static func trouble(tree: SceneTree) -> String:
	for p in Party.standing(tree):
		var s := around(tree, p.global_position)
		if s == null:
			return "Somebody is still out there" if p is Teammate else "Only behind a steel door"
		if s.is_open:
			return "Not with the door open"
	var manager := tree.get_first_node_in_group("zombie_manager") as ZombieManager
	for z in manager.alive_zombies():
		if not z.is_unaware() and Party.anybody_near(tree, z.global_position, HUNTED):
			return "They know that you are in here"
	return ""


func _sleep_text() -> String:
	var why := trouble(get_tree())
	var clock := get_tree().get_first_node_in_group("day_night") as DayNight
	return "Sleep until %s" % ("morning" if clock and clock.is_night else "dark") if why == "" else why


func lie_down() -> void:
	var why := trouble(get_tree())
	if why != "":
		Events.notice.emit(why, Events.NOTICE_WARN)
		return
	var spawner := get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner
	spawner.skip_wait()


## Everybody sleeps at once, each on their own computer.
func _on_slept(_seconds: float) -> void:
	var me := Party.me(get_tree())
	if me == null or not holds(me.global_position):
		return
	me.health.heal(HEAL)
	me.needs.add_food(-HUNGER)
	me.needs.add_water(-THIRST)
	me.wounds.sleep()
	Events.slept.emit()
