## Procedural zombie body and animation. Limb meshes are merged, vertex-colored and cached per
## ZombieData, so a horde shares a handful of meshes and one material (the renderer batches them).
class_name ZombieModel
extends Node3D

enum Lod { FULL, REDUCED, FAR }

static var _material: StandardMaterial3D
static var _cache := {}   # ZombieData -> { part name: ArrayMesh }

var hitboxes: Array[Hitbox] = []

var _data: ZombieData
var _joints := {}         # part name -> Node3D pivot
var _meshes := {}         # part name -> MeshInstance3D
var _far_mesh: MeshInstance3D
var _lod := Lod.FULL
var _phase := 0.0
var _seed := 0.0
var _reach := 0.0         # arms raised toward prey
var _fall_dir := Vector3.BACK
var _fall_side := 1.0


## Creates nodes once; `setup` then restyles them for whichever zombie type is spawned.
func build(health: HealthComponent) -> void:
	var hips := _joint("hips", self)
	var spine := _joint("spine", hips)
	var head := _joint("head", spine)
	for side in ["l", "r"]:
		var upper := _joint("arm_" + side, spine)
		_joint("forearm_" + side, upper)
		var thigh := _joint("thigh_" + side, hips)
		_joint("shin_" + side, thigh)
	_far_mesh = MeshInstance3D.new()
	_far_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_far_mesh.visible = false
	add_child(_far_mesh)
	_add_hitbox(head, health, SphereShape3D.new(), 1.0, true)
	_add_hitbox(spine, health, CapsuleShape3D.new(), 1.0, false)
	_add_hitbox(hips, health, CapsuleShape3D.new(), 0.6, false)   # legs


func setup(data: ZombieData) -> void:
	_data = data
	_phase = randf() * TAU
	_seed = randf() * 100.0
	_reach = 0.0
	rotation = Vector3.ZERO
	position = Vector3.ZERO
	var s := data.height_scale
	var w := data.width_scale
	_joints.hips.position = Vector3(0, 0.9 * s, 0)
	_joints.spine.position = Vector3(0, 0.08 * s, 0)
	_joints.head.position = Vector3(0, 0.6 * s, 0)
	for side in ["l", "r"]:
		var x := -1.0 if side == "l" else 1.0
		_joints["arm_" + side].position = Vector3(0.25 * w * x, 0.5 * s, 0)
		_joints["forearm_" + side].position = Vector3(0, -0.3 * s, 0)
		_joints["thigh_" + side].position = Vector3(0.11 * w * x, -0.04 * s, 0)
		_joints["shin_" + side].position = Vector3(0, -0.42 * s, 0)
	if not _cache.has(data):
		_cache[data] = _make_meshes(data)
	for part in _meshes:
		_meshes[part].mesh = _cache[data][part]
	_far_mesh.mesh = _cache[data].far

	(_shape(0) as SphereShape3D).radius = 0.17 * s
	hitboxes[0].position = Vector3(0, 0.13 * s, 0)
	var torso := _shape(1) as CapsuleShape3D
	torso.radius = 0.23 * w
	torso.height = maxf(0.72 * s, torso.radius * 2.0)
	hitboxes[1].position = Vector3(0, 0.28 * s, 0)
	var legs := _shape(2) as CapsuleShape3D
	legs.radius = 0.2 * w
	legs.height = maxf(0.9 * s, legs.radius * 2.0)
	hitboxes[2].position = Vector3(0, -0.45 * s, 0)
	set_lod(Lod.FULL, true)


func set_lod(lod: Lod, force := false) -> void:
	if lod == _lod and not force:
		return
	_lod = lod
	_far_mesh.visible = lod == Lod.FAR
	var shadows := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod == Lod.FULL \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part in _meshes:
		_meshes[part].visible = lod != Lod.FAR
		_meshes[part].cast_shadow = shadows


func set_hitboxes_active(active: bool) -> void:
	for hb in hitboxes:
		hb.set_active(active)


## Locomotion pose. `aggression` 0 = shambling, 1 = reaching for prey.
func animate(delta: float, speed: float, aggression: float) -> void:
	_phase = fmod(_phase + speed * 4.0 / _data.height_scale * delta, TAU)
	if _lod == Lod.FAR:
		_far_mesh.position.y = absf(sin(_phase)) * 0.05
		return
	_reach = lerpf(_reach, aggression, 1.0 - exp(-6.0 * delta))
	var t := Time.get_ticks_msec() * 0.001 + _seed
	var stride := clampf(speed / 3.0, 0.0, 1.0)
	var swing := sin(_phase) * lerpf(0.0, 0.75, minf(speed * 1.2, 1.0)) * lerpf(0.7, 1.1, stride)
	var limp := _data.limp
	_joints.hips.position.y = 0.9 * _data.height_scale - maxf(0.0, sin(_phase)) * 0.07 * limp * minf(speed, 1.0)
	_joints.hips.rotation = Vector3(0, sin(_phase) * 0.12, sin(_phase) * 0.1 * limp)
	_joints.spine.rotation = Vector3(-0.18 - 0.22 * _reach - 0.15 * stride, 0, sin(t * 1.1) * 0.06 + 0.08 * limp)
	_joints.head.rotation = Vector3(0.15 + 0.15 * _reach, sin(t * 0.7) * 0.25 * (1.0 - _reach), 0.25 * limp * sin(t * 0.5))
	_joints.thigh_l.rotation.x = swing * (1.0 - 0.45 * limp)
	_joints.thigh_r.rotation.x = -swing
	_joints.shin_l.rotation.x = -maxf(0.0, -sin(_phase)) * 0.8 * (1.0 - 0.6 * limp) * minf(speed, 1.0)
	_joints.shin_r.rotation.x = -maxf(0.0, sin(_phase)) * 0.8 * minf(speed, 1.0)
	var sway := sin(t * 2.3) * 0.08
	_arm("l", lerpf(-swing * 0.5, 1.35 + sway, _reach), 0.12, lerpf(0.2, 0.15, _reach))
	_arm("r", lerpf(swing * 0.5, 1.2 - sway, _reach), 0.12, lerpf(0.3, 0.35, _reach))


## u: 0..1 through the attack, `hit` = the moment the blow lands.
func pose_attack(u: float, hit: float) -> void:
	if _lod == Lod.FAR:
		return
	var raise := smoothstep(0.0, hit * 0.75, u) * (1.0 - smoothstep(hit * 0.75, hit, u))
	var slam := smoothstep(hit * 0.75, hit, u) * (1.0 - smoothstep(hit, 1.0, u))
	_arm("l", 1.3 + raise * 1.1 - slam * 0.5, 0.2 + slam * 0.3, 0.3 + raise * 0.6)
	_arm("r", 1.3 + raise * 1.3 - slam * 0.6, 0.2 + slam * 0.3, 0.3 + raise * 0.8)
	_joints.spine.rotation.x = -0.25 + raise * 0.35 - slam * 0.45


## u: 0..1. Recoils along `local_dir` (direction the hit pushed, in zombie space).
func pose_stagger(u: float, local_dir: Vector3) -> void:
	var k := sin(PI * minf(u * 1.15, 1.0))
	rotation = Vector3(local_dir.z * 0.18, 0, -local_dir.x * 0.18) * k
	if _lod == Lod.FAR:
		return
	_joints.spine.rotation = Vector3(-0.2 + local_dir.z * 0.6 * k, 0, -local_dir.x * 0.6 * k)
	_joints.head.rotation.x = 0.5 * k
	_arm("l", 0.6 + k * 0.6, -0.5 * k, 0.6)
	_arm("r", 0.4 + k * 0.4, -0.6 * k, 0.5)


func begin_death(local_dir: Vector3) -> void:
	_fall_dir = local_dir
	_fall_side = 1.0 if randf() < 0.5 else -1.0
	set_lod(Lod.REDUCED if _lod == Lod.FAR else _lod)


## u: 0..1 collapse. Knees buckle first, then the body topples along the killing blow.
func pose_death(u: float) -> void:
	var buckle := smoothstep(0.0, 0.45, u)
	var fall := pow(clampf((u - 0.1) / 0.9, 0.0, 1.0), 2.2)
	rotation = Vector3(_fall_dir.z, 0, -_fall_dir.x) * (PI * 0.48) * fall
	position.y = 0.14 * _data.width_scale * fall
	var bend := buckle * (1.0 - fall * 0.7)
	_joints.hips.position.y = _data.height_scale * (0.9 - 0.3 * bend)
	_joints.thigh_l.rotation.x = bend * 1.0 + 0.2 * _fall_side * fall
	_joints.thigh_r.rotation.x = bend * 0.8 - 0.25 * _fall_side * fall
	_joints.shin_l.rotation.x = -bend * 1.7 - 0.3 * fall
	_joints.shin_r.rotation.x = -bend * 1.5
	_joints.spine.rotation = Vector3(-0.25 * bend, 0.3 * _fall_side * fall, 0.15 * _fall_side * fall)
	_joints.head.rotation = Vector3(0.4 * buckle, 0.6 * _fall_side * fall, 0)
	_arm("l", 1.0 * bend + 0.5 * fall, -0.9 * fall, 0.4)
	_arm("r", 0.7 * bend + 0.2 * fall, -1.1 * fall, 0.7)


# ---------------------------------------------------------------- construction

func _arm(side: String, pitch: float, inward: float, elbow: float) -> void:
	_joints["arm_" + side].rotation = Vector3(pitch, 0, inward if side == "l" else -inward)
	_joints["forearm_" + side].rotation.x = elbow


func _joint(part: String, parent: Node3D) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	var mi := MeshInstance3D.new()
	pivot.add_child(mi)
	_joints[part] = pivot
	_meshes[part] = mi
	return pivot


func _add_hitbox(parent: Node3D, health: HealthComponent, shape: Shape3D, mult: float, head: bool) -> void:
	var hb := Hitbox.new()
	hb.health = health
	hb.damage_multiplier = mult
	hb.is_head = head
	var cs := CollisionShape3D.new()
	cs.shape = shape
	hb.add_child(cs)
	parent.add_child(hb)
	hitboxes.append(hb)


func _shape(i: int) -> Shape3D:
	return (hitboxes[i].get_child(0) as CollisionShape3D).shape


static func _make_meshes(d: ZombieData) -> Dictionary:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.9
	var s := d.height_scale
	var w := d.width_scale
	var skin := d.skin_color
	var shirt := d.shirt_color
	var pants := d.pants_color
	var blood := Color(0.28, 0.05, 0.04)
	var dark := Color(0.1, 0.09, 0.08)
	# Each part is a list of [kind, args...] so the far mesh can be assembled from the same shapes.
	var m := {}
	m.hips = MeshMerger.new().box(Vector3(0.34 * w, 0.18 * s, 0.22 * w), Vector3.ZERO, pants)
	m.spine = MeshMerger.new() \
			.capsule(0.2 * w, 0.66 * s, Vector3(0, 0.28 * s, 0), shirt, Vector3(1, 1, 0.72)) \
			.box(Vector3(0.16 * w, 0.2 * s, 0.03), Vector3(0.05 * w, 0.26 * s, -0.14 * w), blood) \
			.capsule(0.06 * w, 0.18 * s, Vector3(0, 0.6 * s, 0), skin)
	m.head = MeshMerger.new() \
			.sphere(0.13 * s, Vector3(0, 0.13 * s, 0), skin, Vector3(0.95, 1.1, 1.0)) \
			.box(Vector3(0.09, 0.035, 0.03) * s, Vector3(0, 0.055 * s, -0.12 * s), blood) \
			.sphere(0.022 * s, Vector3(-0.045 * s, 0.15 * s, -0.12 * s), Color(0.95, 0.85, 0.45)) \
			.sphere(0.022 * s, Vector3(0.045 * s, 0.15 * s, -0.12 * s), Color(0.95, 0.85, 0.45)) \
			.sphere(0.132 * s, Vector3(0, 0.175 * s, 0.025 * s), dark, Vector3(0.9, 0.75, 0.95))
	for side in ["l", "r"]:
		m["arm_" + side] = MeshMerger.new().capsule(0.065 * w, 0.32 * s, Vector3(0, -0.14 * s, 0), shirt)
		m["forearm_" + side] = MeshMerger.new() \
				.capsule(0.05 * w, 0.3 * s, Vector3(0, -0.13 * s, 0), skin) \
				.box(Vector3(0.07 * w, 0.11 * s, 0.05 * w), Vector3(0, -0.31 * s, 0), blood if side == "r" else skin)
		m["thigh_" + side] = MeshMerger.new().capsule(0.085 * w, 0.46 * s, Vector3(0, -0.2 * s, 0), pants)
		m["shin_" + side] = MeshMerger.new() \
				.capsule(0.068 * w, 0.42 * s, Vector3(0, -0.19 * s, 0), pants) \
				.box(Vector3(0.11 * w, 0.08 * s, 0.24 * s), Vector3(0, -0.4 * s, -0.05 * s), dark)
	var out := {}
	for part in m:
		out[part] = m[part].commit(_material)
	# Far LOD: one crude mesh with the arms already reaching.
	var far := MeshMerger.new()
	far.box(Vector3(0.3 * w, 0.85 * s, 0.2 * w), Vector3(0, 0.45 * s, 0), pants)
	far.box(Vector3(0.44 * w, 0.62 * s, 0.26 * w), Vector3(0, 1.22 * s, -0.05), shirt)
	far.box(Vector3(0.22, 0.27, 0.23) * s, Vector3(0, 1.68 * s, -0.12), skin)
	for x in [-0.25, 0.25]:
		far.box(Vector3(0.1 * w, 0.1 * s, 0.55 * s), Vector3(x * w, 1.4 * s, -0.35 * s), skin)
	out.far = far.commit(_material)
	return out
