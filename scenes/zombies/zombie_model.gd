## A zombie's body and procedural animation: one skinned mesh on a 23-bone skeleton (11 limbs that move, hands that keep their claw), dressed at
## random from its ZombieData. Far away it switches to a cheap unskinned stand-in.
class_name ZombieModel
extends Node3D

enum Lod { FULL, REDUCED, FAR }

## How the dead walk; each has its own way and keeps it. How often it steps, share of a stride a foot is down, how high it
## lifts, how far the body leans over, how it rocks, how it lurches.
enum Walk { DRAGS, STIFF, FALLS_FORWARD, SHUFFLES }
const WALKS := {
	Walk.DRAGS: [0.88, 0.62, 0.09, 0.2, 0.1, 0.055],
	Walk.STIFF: [1.05, 0.58, 0.045, 0.02, 0.17, 0.02],
	Walk.FALLS_FORWARD: [1.18, 0.54, 0.13, 0.42, 0.07, 0.07],
	Walk.SHUFFLES: [1.3, 0.7, 0.03, 0.24, 0.06, 0.025],
}
const ANKLE := 0.09
const SOLE := 0.13                     ## from the ankle to the ball of the foot
const REACH := 0.78                    ## most ground a foot covers while it carries
const BRACED := 0.6                    ## how far up the arms are before the first blow
const MATERIAL := preload("res://assets/materials/character.tres")


## Pose of one bone. Poses are worked out here and handed to the skeleton in one go.
class Joint:
	var position := Vector3.ZERO
	var rotation := Vector3.ZERO

	func transform() -> Transform3D:
		return Transform3D(Basis.from_euler(rotation), position)


var hitboxes: Array[Hitbox] = []

var _data: ZombieData
var _body: CharacterBody
var _joints := {}         # bone name -> Joint
var _order: Array[Joint] = []
# The same ones by name: looked up many thousand times a second.
var _hips: Joint
var _spine: Joint
var _head: Joint
var _thigh_l: Joint
var _thigh_r: Joint
var _shin_l: Joint
var _shin_r: Joint
var _arm_l: Joint
var _arm_r: Joint
var _forearm_l: Joint
var _forearm_r: Joint
var _skeleton: Skeleton3D
var _mesh: MeshInstance3D
var _far_mesh: MeshInstance3D
## Physics ticks per walking pose: 1 close up, more when far away or behind the camera.
var pose_every := 1

var stare := 0.0                   ## 1 = head back, looking up at the wall; for the next pose only
var charging := false              ## runs instead of slamming, for pose_special

var _held := 0.0
var _skipped := randi() % 3        # so the horde doesn't pose all at once
var _lod := Lod.FULL
var _phase := 0.0
var _walk := Walk.DRAGS
var _bad := 1.0                    # the worse leg: -1 left, 1 right
var _thigh := 0.42                 # lengths of the leg
var _shin := 0.4
var _seed := 0.0
var _scale := 1.0
var _look := Vector4.ZERO
var _stare := 0.0
var _reach := 0.0         # arms raised toward prey
var _fall_dir := Vector3.BACK
var _fall_side := 1.0
var _flames: GPUParticles3D
var _extras: Node3D                # what it wears besides its clothes
var _ragdoll := ZombieRagdoll.new()

static var _flame_count := 0


## Creates nodes once; `setup` then restyles them for whichever zombie type is spawned.
func build(health: HealthComponent) -> void:
	_skeleton = Skeleton3D.new()
	for b in CharacterBody.BONES:
		_skeleton.add_bone(b)
	for b in CharacterBody.BONES.slice(0, CharacterBody.LIMBS):
		var j := Joint.new()
		_joints[b] = j
		_order.append(j)
		set("_" + b, j)
	add_child(_skeleton)
	_mesh = MeshInstance3D.new()
	_mesh.material_override = MATERIAL
	_mesh.extra_cull_margin = 0.6
	_skeleton.add_child(_mesh)
	_mesh.skeleton = NodePath("..")
	_far_mesh = MeshInstance3D.new()
	_far_mesh.material_override = MATERIAL
	_far_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_far_mesh.visible = false
	add_child(_far_mesh)
	_add_hitbox(health, SphereShape3D.new(), 1.0, true)
	_add_hitbox(health, CapsuleShape3D.new(), 1.0, false)
	_add_hitbox(health, CapsuleShape3D.new(), 0.6, false)   # legs


func setup(data: ZombieData) -> void:
	_data = data
	_phase = randf() * TAU
	_seed = randf() * 100.0
	_walk = [Walk.DRAGS, Walk.DRAGS, Walk.STIFF, Walk.FALLS_FORWARD, Walk.SHUFFLES].pick_random()
	_bad = 1.0 if randf() < 0.5 else -1.0
	_reach = 0.0
	_stare = 0.0
	rotation = Vector3.ZERO
	position = Vector3.ZERO
	_scale = data.height_scale * randf_range(0.96, 1.04)
	_body = data.bodies.pick_random()
	_thigh = absf(_body.offset("shin_r").y)
	_shin = _body.joints.hips.y + _body.offset("thigh_r").y - _thigh - ANKLE
	_ragdoll.stop()
	_body.apply_rest(_skeleton)
	_skeleton.set_bone_pose_scale(CharacterBody.BONES.find("head"), Vector3.ONE)
	for b: String in _joints:
		_joints[b].position = _body.offset(b)
		_joints[b].rotation = Vector3.ZERO
	CharacterBody.pose_fingers(_skeleton, 0, randf_range(0.25, 0.6), 0.1)
	CharacterBody.pose_fingers(_skeleton, 1, randf_range(0.25, 0.6), 0.1)
	_mesh.mesh = _body.mesh
	_mesh.skin = _body.skin
	_far_mesh.mesh = _body.far_mesh
	_skeleton.scale = Vector3.ONE * _scale
	_far_mesh.scale = Vector3.ONE * _scale
	_dress()
	set_burning(false)
	_wear(data.id)

	var s := _scale
	var w := data.width_scale
	(_shape(0) as SphereShape3D).radius = 0.17 * s
	var torso := _shape(1) as CapsuleShape3D
	torso.radius = 0.23 * w
	torso.height = maxf(0.72 * s, torso.radius * 2.0)
	var legs := _shape(2) as CapsuleShape3D
	legs.radius = 0.2 * w
	legs.height = maxf(0.9 * s, legs.radius * 2.0)
	_apply_pose()
	set_lod(Lod.FULL, true)


## Kyle still has his hat on, and a chain around his neck.
func _wear(id: StringName) -> void:
	if _extras:
		_extras.queue_free()
		_extras = null
	if id != &"kyle":
		return
	_extras = _hang_on("head")
	var k := MeshKit.new()
	var paper := Color(0.82, 0.78, 0.66)
	for s: float in [-1.0, 1.0]:
		k.block(Vector3(0.012, 0.085, 0.27), MeshKit.place(Vector3(s * 0.062, 0.265, -0.01), Vector3(0, 0, s * 0.42)), paper, 0.0, 0.95, 0.002)
		k.block(Vector3(0.014, 0.03, 0.272), MeshKit.place(Vector3(s * 0.082, 0.235, -0.01), Vector3(0, 0, s * 0.42)), Color(0.5, 0.09, 0.05), 0.0, 0.95, 0.002)
	for i in 10:                         # around the neck
		var a := TAU * i / 10.0
		k.block(Vector3(0.05, 0.02, 0.03), MeshKit.place(Vector3(cos(a) * 0.085, 0.0, sin(a) * 0.085), Vector3(0.6 * (i % 2), -a, 0)), Color(0.32, 0.3, 0.28), 0.8, 0.45, 0.004)
	for i in 14:                         # and down the back
		k.block(Vector3(0.022, 0.045, 0.034), MeshKit.place(Vector3(0.02, -0.03 - i * 0.042, 0.1 + sin(i * 0.4) * 0.02 + i * 0.012), Vector3(0.2, 1.57 * (i % 2), 0)), Color(0.32, 0.3, 0.28), 0.8, 0.45, 0.004)
	k.instance(_extras, Vector3.ZERO, 40.0)


## What it has on its back. Whoever wears it can be told from afar.
func carry(item: ItemData) -> Node3D:
	var back := _hang_on("spine")
	if item.is_weapon():
		var model := item.weapon.model.instantiate() as Node3D
		model.position = Vector3(0.0, 0.28, 0.2)
		model.rotation = Vector3(PI * 0.5, 0.0, 0.7)
		back.add_child(model)
	var k := MeshKit.new()
	k.block(Vector3(0.34, 0.42, 0.17), MeshKit.place(Vector3(0, 0.24, 0.17)), Color(0.45, 0.16, 0.04), 0.0, 0.9, 0.04)
	k.block(Vector3(0.24, 0.17, 0.06), MeshKit.place(Vector3(0, 0.15, 0.27)), Color(0.36, 0.12, 0.03), 0.0, 0.9, 0.02)
	for s: float in [-0.11, 0.11]:
		k.block(Vector3(0.04, 0.4, 0.02), MeshKit.place(Vector3(s, 0.28, -0.13)), Color(0.2, 0.1, 0.05), 0.0, 0.9, 0.005)
	k.instance(back, Vector3.ZERO, 160.0)
	return back


func _hang_on(bone: String) -> BoneAttachment3D:
	var at := BoneAttachment3D.new()
	at.bone_name = bone
	_skeleton.add_child(at)
	return at


## Bloodier the more hurt it is.
func set_wounds(damage_ratio: float) -> void:
	_look.y = maxf(_look.y, 0.4 + damage_ratio * 0.6)
	for mi: MeshInstance3D in [_mesh, _far_mesh]:
		mi.set_instance_shader_parameter("look", _look)


## Flames around the body. Only a dozen zombies get visible ones, the rest burn unseen in the crowd.
func set_burning(on: bool) -> void:
	if on and _flames == null and _flame_count < 12:
		_flame_count += 1
		_flames = SkillFx.flames(0.2, 14)
		add_child(_flames)
	if _flames:
		_flames.position.y = 0.8 * _scale
		_flames.emitting = on


func set_lod(lod: Lod, force := false) -> void:
	if lod == _lod and not force:
		return
	_lod = lod
	_far_mesh.visible = lod == Lod.FAR
	_mesh.visible = lod != Lod.FAR
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod == Lod.FULL \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func set_hitboxes_active(active: bool) -> void:
	for hb in hitboxes:
		hb.set_active(active)


## Locomotion pose. `aggression` 0 = shambling, 1 = reaching for prey.
func animate(delta: float, speed: float, aggression: float) -> void:
	var way: Array = WALKS[_walk]
	var steps := minf((0.42 + 0.44 * speed) * way[0], 1.7) / _data.height_scale        # strides a second
	_phase = fmod(_phase + TAU * steps * minf(speed * 4.0, 1.0) * delta, TAU)
	if _lod == Lod.FAR:
		_far_mesh.position.y = absf(sin(_phase)) * 0.05
		_far_mesh.rotation.z = sin(_phase) * 0.05
		return
	# Full poses only as often as anyone could tell.
	_held += delta
	_skipped += 1
	if _skipped < pose_every:
		return
	delta = _held
	_held = 0.0
	_skipped = 0
	_reach = lerpf(_reach, aggression, 1.0 - exp(-6.0 * delta))
	var t := Time.get_ticks_msec() * 0.001 + _seed
	var going := minf(speed * 2.5, 1.0)
	var rush := clampf((speed - 1.6) / 3.0, 0.0, 1.0)
	var length := speed / maxf(steps, 0.1) / _scale
	var ground := minf(length * lerpf(way[1], 0.36, rush), REACH)
	var share := clampf(ground / maxf(length, 0.01), 0.1, 0.8)
	var mid := PI * share
	var carries := cos(_phase - mid)                              # 1 on the left leg, -1 on the right one
	var limp := _data.limp
	# The body falls onto the bad leg and is thrown forward by the good one.
	var sag := maxf(-carries * -_bad, 0.0) * limp * (1.0 if _walk == Walk.DRAGS else 0.35)
	var lurch: float = sin(_phase * 2.0 - mid * 2.0) * way[5] * going
	var rock: float = -carries * way[4] * going
	var feet := [_foot(0, share, ground, going, way), _foot(1, share, ground, going, way)]
	# As high as the legs allow, so both feet stay on the ground.
	var high: float = _thigh + _shin - 0.012
	var top := INF
	for f: Vector2 in feet:
		top = minf(top, f.y + sqrt(maxf(high * high - f.x * f.x, 0.05)))
	var drop := maxf(high - top, 0.0) + sag * 0.05 * going + (0.004 if _walk == Walk.STIFF else 0.014)
	_hips.position = Vector3(rock * 0.22, _body.joints.hips.y - drop, -lurch * 0.6)
	_hips.rotation = Vector3(0, -cos(_phase) * (0.1 + 0.12 * rush), rock * 0.5 - sag * 0.05 * _bad)
	_leg(_thigh_l, _shin_l, feet[0], drop, lurch, -1.0)
	_leg(_thigh_r, _shin_r, feet[1], drop, lurch, 1.0)
	var over: float = way[3] * (0.35 + 0.65 * going) * (1.0 - 0.4 * _reach)
	_spine.rotation = Vector3(-0.08 - over - 0.2 * _reach - 0.18 * rush - lurch * 0.9, cos(_phase - 0.3) * (0.12 + 0.12 * rush) * going,
			sin(t * 1.1) * 0.05 - rock * 0.9 + _bad * (0.1 * limp + sag * 0.12))
	# The head hangs and lolls after the body, until there is something to look at.
	var loll := cos(_phase - mid - 0.9)
	_head.rotation = Vector3(lerpf(-0.12, 0.12, _reach) + over * 0.75 * maxf(_reach, 0.35) + sin(_phase * 2.0 - 1.2) * 0.05 * going, sin(t * 0.7) * 0.25 * (1.0 - _reach),
			loll * 0.1 * going + 0.22 * limp * -_bad * (1.0 - 0.5 * _reach))
	_stare = lerpf(_stare, stare * (1.0 - minf(speed * 2.0, 1.0)), 1.0 - exp(-3.0 * delta))
	stare = 0.0
	if _stare > 0.01:
		_head.rotation = _head.rotation.lerp(Vector3(0.62, sin(t * 0.23) * 0.06, 0.1 * limp), _stare)
		_spine.rotation = _spine.rotation.lerp(Vector3(0.04, 0, sin(t * 0.6) * 0.035), _stare)
	# Dead weight on the way, claws once there is prey: never both at the same height.
	var sway := sin(t * 2.3) * 0.08 + lurch * 1.2
	var swing := cos(_phase - 0.75) * 0.22 * going
	var hang := over * 0.8
	var one := 1.28 + 0.22 * sin(_seed)
	var other := 1.18 - 0.3 * sin(_seed * 1.7)
	var drawn := 0.9 if _walk == Walk.SHUFFLES else 0.0             # one arm held against the chest
	_arm("l", lerpf(hang - swing + drawn * 0.35 * float(_bad < 0.0), one + sway, _reach), lerpf(-0.06 if _walk != Walk.STIFF else -0.2, 0.12, _reach),
			lerpf(0.18 + maxf(-swing, 0.0) + drawn * float(_bad < 0.0), 0.2 + 0.2 * absf(sin(_seed)), _reach))
	_arm("r", lerpf(hang + swing + drawn * 0.35 * float(_bad > 0.0), other - sway, _reach), lerpf(-0.06 if _walk != Walk.STIFF else -0.2, 0.12, _reach),
			lerpf(0.18 + maxf(swing, 0.0) + drawn * float(_bad > 0.0), 0.45 - 0.25 * absf(sin(_seed)), _reach))
	_apply_pose()


## Where a foot is: x ahead of the hip, y how far the ankle is above its place on the ground.
func _foot(i: int, share: float, ground: float, going: float, way: Array) -> Vector2:
	var p := fposmod(_phase / TAU + 0.5 * i, 1.0)
	var worse := (_bad > 0.0) == (i == 1)
	var drags := worse and _walk == Walk.DRAGS
	var front := ground * (0.24 if drags else 0.52)              # the bad leg never gets ahead
	var back := front - ground
	var at := Vector2.ZERO
	if p < share:
		at.x = lerpf(front, back, p / share)
	else:
		var t := (p - share) / (1.0 - share)
		var v := -ground * (1.0 - share) / share
		at.x = Gait._hermite(back, front, v * 0.45, v * 0.3, t)
		at.y = way[2] * (0.12 if drags else 1.0) * (1.0 + clampf(ground - 0.5, 0.0, 0.3) * 4.0) * sin(PI * pow(t, 0.8))
	at *= going
	# The foot is stiff: behind the body it stands on its toes, ahead of it on the heel.
	var tilt := atan2(at.x, _thigh + _shin)
	at.y += SOLE * sin(maxf(-tilt, 0.0)) * 0.95 + 0.05 * sin(maxf(tilt, 0.0))
	return at


## Bends hip and knee so that the ankle gets there.
func _leg(thigh: Joint, shin: Joint, foot: Vector2, drop: float, lurch: float, side: float) -> void:
	var ahead := foot.x - lurch * 0.6
	var down := _thigh + _shin - drop - foot.y
	var far := clampf(sqrt(ahead * ahead + down * down), 0.2, (_thigh + _shin) * 0.999)
	var bend := acos(clampf((_thigh * _thigh + far * far - _shin * _shin) / (2.0 * _thigh * far), -1.0, 1.0))
	var knee := PI - acos(clampf((_thigh * _thigh + _shin * _shin - far * far) / (2.0 * _thigh * _shin), -1.0, 1.0))
	var out := -0.32 if _walk == Walk.DRAGS and side == _bad else -0.05         # dragged along with the toes out
	thigh.rotation = Vector3(atan2(ahead, down) + bend, out * side, side * (0.07 if _walk == Walk.STIFF else 0.02) - _hips.rotation.z)
	shin.rotation = Vector3(-knee, 0, 0)


## u: 0..1 through the attack, `hit` = the moment the blow lands.
func pose_attack(u: float, hit: float, braced := false) -> void:
	if _lod == Lod.FAR:
		return
	var raise := smoothstep(0.0, hit * 0.75, u) * (1.0 - smoothstep(hit * 0.75, hit, u))
	if braced and u < hit:
		raise = maxf(raise, BRACED * (1.0 - smoothstep(hit * 0.75, hit, u)))
	var slam := smoothstep(hit * 0.75, hit, u) * (1.0 - smoothstep(hit, 1.0, u))
	_arm("l", 1.3 + raise * 1.1 - slam * 0.5, 0.2 + slam * 0.3, 0.3 + raise * 0.6)
	_arm("r", 1.3 + raise * 1.3 - slam * 0.6, 0.2 + slam * 0.3, 0.3 + raise * 0.8)
	_spine.rotation.x = -0.25 + raise * 0.35 - slam * 0.45
	_apply_pose()


## Arms up, about to strike: the warning before the first blow.
func pose_brace(since: float) -> void:
	if _lod == Lod.FAR:
		return
	var up := smoothstep(0.0, 0.25, since) * BRACED
	var shiver := sin(since * 21.0 + _seed) * 0.07 * up
	_arm("l", 1.3 + up * 1.1 + shiver, 0.2, 0.3 + up * 0.6)
	_arm("r", 1.3 + up * 1.3 - shiver, 0.2, 0.3 + up * 0.8)
	_spine.rotation.x = -0.25 + up * 0.35 + shiver * 0.5
	_apply_pose()


## Both arms up at somebody who stands higher, groping for a leg.
func pose_reach(t: float, delta: float) -> void:
	if _skip(delta):
		return
	t += _seed
	_stance(0.02)
	_hips.rotation = Vector3(0.05, sin(t * 2.1) * 0.1, 0)
	_spine.rotation = Vector3(0.12, sin(t * 2.7) * 0.12, sin(t * 1.9) * 0.08)
	_head.rotation = Vector3(0.5, sin(t * 3.1) * 0.15, sin(t * 1.3) * 0.15)
	_arm("l", 2.35 + sin(t * 5.3) * 0.28, 0.1, 0.3 + maxf(sin(t * 3.7), 0.0) * 0.5)
	_arm("r", 2.35 - sin(t * 4.7) * 0.28, 0.1, 0.3 + maxf(-sin(t * 4.1), 0.0) * 0.5)
	_apply_pose()


## On its knees, both hands in something on the ground. `up` 1 = it has raised its head.
func pose_feed(t: float, up: float, delta: float) -> void:
	if _skip(delta):
		return
	t += _seed
	var tear := maxf(sin(t * 2.6), 0.0) * (1.0 - up)
	_hips.position.y = _body.joints.hips.y - 0.4
	_hips.rotation = Vector3(-0.15, 0, sin(t * 0.8) * 0.05)
	_thigh_l.rotation = Vector3(0.35, 0, -0.14)
	_thigh_r.rotation = Vector3(0.2, 0, 0.14)
	_shin_l.rotation = Vector3(-1.75, 0, 0)
	_shin_r.rotation = Vector3(-1.65, 0, 0)
	_spine.rotation = Vector3(lerpf(-0.95, -0.35, up) + tear * 0.2, sin(t * 1.3) * 0.1, 0)
	_head.rotation = Vector3(lerpf(-0.25, 0.4, up) + sin(t * 5.2) * 0.08 * (1.0 - up), 0, sin(t * 2.6) * 0.18 * (1.0 - up))
	_arm("l", lerpf(1.15, 0.7, up) + sin(t * 2.6) * 0.18, 0.18, 0.75 + tear * 0.9)
	_arm("r", lerpf(1.05, 0.6, up) - sin(t * 2.6 + 0.7) * 0.18, 0.18, 0.8 + tear * 0.6)
	_apply_pose()


## Bent backwards by somebody behind it; claws at the arm around its neck until it can't any more.
func pose_held(t: float, length: float, delta: float) -> void:
	if _skip(delta):
		return
	var u := t / maxf(length, 0.1)
	var pull := smoothstep(0.0, 0.16, u)
	var limp := smoothstep(0.62, 0.95, u)
	var fight := pull * (1.0 - limp)
	_stance(0.1 * pull + 0.3 * limp)
	_hips.rotation = Vector3(0.12 * pull, sin(t * 11.0) * 0.12 * fight, 0)
	_spine.rotation = Vector3(0.38 * pull - 0.5 * limp, sin(t * 13.0) * 0.12 * fight, sin(t * 9.0) * 0.1 * fight)
	_head.rotation = Vector3(0.6 * pull - 0.9 * limp, 0.35 * limp, 0.25 * pull)
	_arm("l", (2.5 + sin(t * 17.0) * 0.15) * fight + 0.1, 0.3 * fight, 2.1 * fight + 0.15)
	_arm("r", (2.4 - sin(t * 15.0) * 0.18) * fight + 0.1, 0.3 * fight, 2.2 * fight + 0.15)
	_apply_pose()


## Pulled along backwards by the neck: leaning into the arms that hold it, heels dragging.
func pose_dragged(t: float, speed: float, delta: float) -> void:
	if _skip(delta):
		return
	var on := smoothstep(0.0, 0.3, t)
	var kick := sin(t * 5.0) * 0.16 * on
	_stance(0.16 * on)
	_hips.rotation = Vector3(0.3 * on, sin(t * 6.0) * 0.08, 0)
	_spine.rotation = Vector3(0.2 * on, sin(t * 7.0) * 0.1, sin(t * 5.0) * 0.06)
	_head.rotation = Vector3(0.45 * on, 0, 0.2 * on)
	_thigh_l.rotation = Vector3(0.5 * on + kick * (1.0 + speed), 0, 0)
	_thigh_r.rotation = Vector3(0.35 * on - kick * (1.0 + speed), 0, 0)
	_shin_l.rotation = Vector3(-0.25 * on, 0, 0)
	_shin_r.rotation = Vector3(-0.2 * on, 0, 0)
	_arm("l", (2.4 + sin(t * 8.0) * 0.12) * on, 0.3 * on, 2.1 * on)
	_arm("r", (2.3 - sin(t * 7.0) * 0.12) * on, 0.3 * on, 2.2 * on)
	_apply_pose()


## Has somebody by the arms, and its teeth keep snapping at their face.
func pose_grapple(t: float, delta: float) -> void:
	if _skip(delta):
		return
	var snap := maxf(sin(t * 7.5 + _seed), 0.0)
	_stance(0.06)
	_thigh_l.rotation.x = 0.35 + sin(t * 4.0) * 0.12
	_thigh_r.rotation.x = -0.3
	_hips.rotation = Vector3(-0.12, sin(t * 5.0) * 0.1, 0)
	_spine.rotation = Vector3(-0.3 - snap * 0.22, sin(t * 6.1) * 0.12, sin(t * 3.7) * 0.1)
	_head.rotation = Vector3(0.45 - snap * 0.45, sin(t * 8.3) * 0.25, sin(t * 4.1) * 0.2)
	_arm("l", 1.45 + sin(t * 6.0) * 0.08, 0.12, 0.35)
	_arm("r", 1.4 - sin(t * 5.0) * 0.08, 0.12, 0.4)
	_apply_pose()


## Full poses only as often as anyone could tell. True: not this time.
func _skip(delta: float) -> bool:
	_held += delta
	_skipped += 1
	if _lod == Lod.FAR or _skipped < pose_every:
		return true
	_held = 0.0
	_skipped = 0
	return false


## `u` 0..1 through the warning, `since` seconds into the move itself.
func pose_special(kind: SpecialData.Kind, u: float, since: float, delta: float) -> void:
	if _lod == Lod.FAR:
		return
	var t := Time.get_ticks_msec() * 0.001 + _seed
	var wind := smoothstep(0.0, 0.8, u)
	var go := smoothstep(0.0, 0.14, since)
	var done := smoothstep(0.35, 1.0, since)
	match kind:
		SpecialData.Kind.SPIT:
			_stance(0.05)
			_spine.rotation = Vector3(0.42 * wind * (1.0 - go) - 0.75 * go * (1.0 - done), sin(t * 18.0) * 0.05 * wind, 0)
			_head.rotation = Vector3(0.45 * wind * (1.0 - go) - 0.1 * go, 0, 0)
			_arm("l", -0.5 * wind + 0.7 * go, -0.45, 0.6)
			_arm("r", -0.5 * wind + 0.7 * go, -0.45, 0.6)
		SpecialData.Kind.POUNCE:
			var air := go * (1.0 - done)
			_stance(0.42 * wind * (1.0 - go))
			_spine.rotation = Vector3(-0.95 * wind * (1.0 - go) - 0.7 * air, 0, 0)
			_head.rotation = Vector3(0.7 * wind, 0, 0)
			_thigh_l.rotation.x = lerpf(_thigh_l.rotation.x, -0.7, air)
			_thigh_r.rotation.x = lerpf(_thigh_r.rotation.x, -0.3, air)
			_arm("l", -0.7 * wind * (1.0 - go) + 2.5 * go, -0.2, 0.5)
			_arm("r", -0.7 * wind * (1.0 - go) + 2.6 * go, -0.2, 0.4)
		SpecialData.Kind.WAIL:
			var shake := sin(t * 34.0) * 0.03 * wind
			_stance(0.0)
			_spine.rotation = Vector3(0.35 * wind * (1.0 - done), shake, 0)
			_head.rotation = Vector3(0.55 * wind * (1.0 - done) + shake, shake * 2.0, 0)
			_arm("l", 0.3 + 0.2 * wind, -1.15 * wind * (1.0 - done), 0.5 + shake * 3.0)
			_arm("r", 0.3 + 0.2 * wind, -1.15 * wind * (1.0 - done), 0.5 - shake * 3.0)
		SpecialData.Kind.BURST:
			var tremble := sin(t * 40.0) * 0.06 * u
			_stance(0.1 * u)
			_spine.rotation = Vector3(0.3 * u, tremble, tremble)
			_head.rotation = Vector3(0.5 * u, 0, tremble)
			_arm("l", 0.9, 0.3 * u, 1.5)
			_arm("r", 0.9, 0.3 * u, 1.5)
			_skeleton.scale = Vector3(1.0 + 0.16 * u, 1.0, 1.0 + 0.16 * u) * _scale
		_:
			if since > 0.0 and charging:
				animate(delta, 7.5, 0.4)
				_spine.rotation.x = -0.85
				_head.rotation.x = 0.3
				_arm("l", -0.6, -0.4, 0.9)
				_arm("r", -0.6, -0.4, 0.9)
			else:
				_stance(0.12 * wind + 0.2 * go * (1.0 - done))
				_spine.rotation = Vector3(0.32 * wind * (1.0 - go) - 1.0 * go * (1.0 - done), 0, 0)
				_head.rotation = Vector3(0.2 * wind, 0, 0)
				_arm("l", 2.9 * wind * (1.0 - go) + 1.5 * go * (1.0 - done), 0.1, 0.35)
				_arm("r", 2.9 * wind * (1.0 - go) + 1.5 * go * (1.0 - done), 0.1, 0.35)
	_apply_pose()


## Both feet planted, hips lowered by `drop`.
func _stance(drop: float) -> void:
	_hips.position.y = _body.joints.hips.y - drop
	_hips.rotation = Vector3.ZERO
	var bend := acos(clampf(1.0 - drop / 0.86, -1.0, 1.0))
	_thigh_l.rotation = Vector3(bend + 0.2, 0, -0.08)
	_thigh_r.rotation = Vector3(bend - 0.1, 0, 0.08)
	_shin_l.rotation = Vector3(-bend * 2.0 - 0.1, 0, 0)
	_shin_r.rotation = Vector3(-bend * 2.0 - 0.1, 0, 0)


## u: 0..1. Recoils along `local_dir` (direction the hit pushed, in zombie space).
func pose_stagger(u: float, local_dir: Vector3) -> void:
	var k := sin(PI * minf(u * 1.15, 1.0))
	rotation = Vector3(local_dir.z * 0.18, 0, -local_dir.x * 0.18) * k
	if _lod == Lod.FAR:
		return
	_spine.rotation = Vector3(-0.2 + local_dir.z * 0.6 * k, 0, -local_dir.x * 0.6 * k)
	_head.rotation.x = 0.5 * k
	_arm("l", 0.6 + k * 0.6, -0.5 * k, 0.6)
	_arm("r", 0.4 + k * 0.4, -0.6 * k, 0.5)
	_apply_pose()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_ragdoll.stop()
		if _flames:
			_flame_count -= 1


## Decides how it goes down: where it was hit, by what, and how it was moving.
func begin_death(info: DamageInfo, momentum: Vector3) -> void:
	var to_local := global_basis.orthonormalized().inverse()
	var blow := to_local * info.direction
	blow.y = 0.0
	blow = blow.normalized() if blow.length() > 0.01 else Vector3.BACK
	_fall_dir = blow
	_fall_side = 1.0 if randf() < 0.5 else -1.0
	set_wounds(1.0)
	var far := _lod == Lod.FAR
	set_lod(Lod.REDUCED if far else _lod)
	if info.is_headshot and not far and (info.amount > 160.0 or info.type == DamageInfo.Type.MELEE and info.amount > 100.0):
		_burst_head()
	if far or ZombieRagdoll.falling >= ZombieRagdoll.LIMIT:
		return
	rotation = Vector3.ZERO
	_ragdoll.start(_body, _bone_places(), to_local * momentum / _scale)
	_find_surroundings()
	_throw(info, blow)


## True while the body is still moving under its own weight.
func fall(delta: float) -> bool:
	if _ragdoll.finished:
		return false
	_ragdoll.step(delta)
	if _lod != Lod.FAR:
		_ragdoll.apply(_skeleton)
	return true


func has_ragdoll() -> bool:
	return not _ragdoll.finished


## The last push, by kind of death.
func _throw(info: DamageInfo, blow: Vector3) -> void:
	var r := _ragdoll
	var side := blow.cross(Vector3.UP) * _fall_side
	var light := 1.0 / clampf(_data.width_scale * _data.height_scale, 0.7, 2.2)
	var heft := clampf(info.impulse / 4.0, 0.6, 2.4) * light
	const CHEST: Array = [ZombieRagdoll.NECK, ZombieRagdoll.SHOULDER_L, ZombieRagdoll.SHOULDER_R, ZombieRagdoll.HEAD]
	r.twitch(randf_range(0.0, 1.6))
	match info.type:
		DamageInfo.Type.EXPLOSION:
			# Off its feet, tumbling.
			r.push_all((blow * randf_range(2.8, 4.8) + Vector3.UP * randf_range(2.8, 4.4)) * light)
			r.spin(Vector3(randf_range(-5, 5), randf_range(-4, 4), randf_range(-5, 5)))
			r.push([ZombieRagdoll.HAND_L, ZombieRagdoll.HAND_R, ZombieRagdoll.FOOT_L], blow * 3.0 + Vector3.UP * 2.0)
		DamageInfo.Type.MELEE:
			# Swept aside by the swing.
			r.stiffen(randf_range(0.05, 0.3))
			r.push(CHEST, (blow * 2.6 + side * 1.6 + Vector3.UP * 0.8) * heft)
			r.push([ZombieRagdoll.WAIST, ZombieRagdoll.HIP_L, ZombieRagdoll.HIP_R], blow * 1.5 * heft)
			r.spin(Vector3.UP * _fall_side * 4.0 * heft)
		DamageInfo.Type.FIRE:
			# Sinks to its knees and tips over.
			r.push(CHEST, Vector3(randf_range(-0.6, 0.6), 0.0, -0.9))
			r.twitch(2.4)
		_:
			if info.is_headshot:
				if randf() < 0.55:
					# Head snaps back, everything else simply stops working.
					r.push([ZombieRagdoll.HEAD], blow * 5.5 * heft + Vector3.UP * 1.2)
					r.push([ZombieRagdoll.NECK], blow * 1.4 * heft)
				else:
					# Goes over like a plank.
					r.stiffen(randf_range(0.5, 0.9))
					r.push(CHEST, blow * 2.4 * heft)
					r.push([ZombieRagdoll.HEAD], blow * 2.5 * heft)
			elif info.position.y < global_position.y + 0.8 * _scale:
				# Legs shot away: down onto the hands.
				var leg := randi() % 2
				r.push([ZombieRagdoll.KNEE_L + leg, ZombieRagdoll.FOOT_L + leg], blow * 4.0 * heft)
				r.push(CHEST, -blow * 1.2)
			elif randf() < 0.4:
				# Hit in the shoulder: spun around.
				r.stiffen(randf_range(0.15, 0.45))
				r.push([ZombieRagdoll.SHOULDER_L if _fall_side > 0.0 else ZombieRagdoll.SHOULDER_R], blow * 4.5 * heft)
				r.spin(Vector3.UP * _fall_side * randf_range(2.0, 5.0))
				r.push(CHEST, blow * 1.1 * heft)
			elif randf() < 0.45:
				# Punched backwards off its feet.
				r.push(CHEST, blow * 3.2 * heft + Vector3.UP * 0.6)
				r.push([ZombieRagdoll.WAIST, ZombieRagdoll.HIP_L, ZombieRagdoll.HIP_R], blow * 2.6 * heft + Vector3.UP * 0.8)
			else:
				# Folds up on the spot, then falls on its face.
				r.push([ZombieRagdoll.WAIST], blow * 1.6 * heft)
				r.push(CHEST, Vector3(0, 0, -1.1))


## Floor under the body and a wall in the way of the fall, in skeleton space.
func _find_surroundings() -> void:
	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3.UP * 0.9
	var to_sk := _skeleton.global_transform.affine_inverse()
	var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * 1.8, Layers.WORLD | Layers.STRUCTURE))
	if down and down.normal.y > 0.6:
		_ragdoll.set_ground(_local_plane(to_sk, down))
	else:
		_ragdoll.set_ground(Plane(Vector3.UP, 0.0))
	var ahead := global_basis.orthonormalized() * _fall_dir * 2.6
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, origin + ahead, Layers.WORLD | Layers.STRUCTURE))
	if wall and absf(wall.normal.y) < 0.4:
		_ragdoll.set_wall(_local_plane(to_sk, wall))


static func _local_plane(to_local: Transform3D, hit: Dictionary) -> Plane:
	var n := (to_local.basis * (hit.normal as Vector3)).normalized()
	return Plane(n, n.dot(to_local * (hit.position as Vector3)))


## Every limb bone in skeleton space, from the current pose.
func _bone_places() -> Dictionary:
	var places := {}
	for b: String in _joints:
		var t: Transform3D = _joints[b].transform()
		places[b] = places[CharacterBody.PARENTS[b]] * t if CharacterBody.PARENTS.has(b) else t
	return places


func _burst_head() -> void:
	_skeleton.set_bone_pose_scale(CharacterBody.BONES.find("head"), Vector3.ONE * 0.02)
	var at := global_position + Vector3.UP * 1.62 * _scale
	Fx.gore(at)


## Plain collapse for the ones far away or when many fall at once. u: 0..1.
func pose_death(u: float) -> void:
	var buckle := smoothstep(0.0, 0.45, u)
	var fall := pow(clampf((u - 0.1) / 0.9, 0.0, 1.0), 2.2)
	rotation = Vector3(_fall_dir.z, 0, -_fall_dir.x) * (PI * 0.48) * fall
	position.y = 0.12 * _data.width_scale * fall
	var bend := buckle * (1.0 - fall * 0.7)
	_hips.position.y = _body.joints.hips.y - 0.3 * bend
	_thigh_l.rotation.x = bend * 1.0 + 0.2 * _fall_side * fall
	_thigh_r.rotation.x = bend * 0.8 - 0.25 * _fall_side * fall
	_shin_l.rotation.x = -bend * 1.7 - 0.3 * fall
	_shin_r.rotation.x = -bend * 1.5
	_spine.rotation = Vector3(-0.25 * bend, 0.3 * _fall_side * fall, 0.15 * _fall_side * fall)
	_head.rotation = Vector3(0.4 * buckle, 0.6 * _fall_side * fall, 0)
	_arm("l", 1.0 * bend + 0.5 * fall, -0.9 * fall, 0.4)
	_arm("r", 0.7 * bend + 0.2 * fall, -1.1 * fall, 0.7)
	_apply_pose()


# ---------------------------------------------------------------- internals

func _arm(side: String, pitch: float, inward: float, elbow: float) -> void:
	if side == "l":
		_arm_l.rotation = Vector3(pitch, 0, inward)
		_forearm_l.rotation.x = elbow
	else:
		_arm_r.rotation = Vector3(pitch, 0, -inward)
		_forearm_r.rotation.x = elbow


## Copies the joints to the skeleton and moves the hitboxes along.
func _apply_pose() -> void:
	_skeleton.set_bone_pose_position(0, _hips.position)
	for i in _order.size():
		_skeleton.set_bone_pose_rotation(i, Quaternion.from_euler(_order[i].rotation))
	var hips: Transform3D = _hips.transform()
	var spine: Transform3D = hips * _spine.transform()
	var head: Transform3D = spine * _head.transform()
	_place_hitbox(0, head, 0.13)
	_place_hitbox(1, spine, 0.28)
	_place_hitbox(2, hips, -0.45)


func _place_hitbox(i: int, bone: Transform3D, up: float) -> void:
	hitboxes[i].transform = Transform3D(bone.basis, (bone * Vector3(0, up, 0)) * _scale)


## Random clothes, skin, hair and amount of old blood.
func _dress() -> void:
	_look = Vector4(_seed, randf_range(0.25, 0.7), randf(), 0.0)
	var shade := randf_range(0.75, 1.1)
	for mi: MeshInstance3D in [_mesh, _far_mesh]:
		mi.set_instance_shader_parameter("look", _look)
	for e: Array in [["skin_color", _data.skins], ["top_color", _data.tops], ["bottom_color", _data.bottoms], ["accent_color", _data.accents]]:
		var c: Color = e[1].pick_random() * shade
		_mesh.set_instance_shader_parameter(e[0], c)
		_far_mesh.set_instance_shader_parameter(e[0], c)


func _add_hitbox(health: HealthComponent, shape: Shape3D, mult: float, head: bool) -> void:
	var hb := Hitbox.new()
	hb.health = health
	hb.damage_multiplier = mult
	hb.is_head = head
	var cs := CollisionShape3D.new()
	cs.shape = shape
	hb.add_child(cs)
	add_child(hb)
	hitboxes.append(hb)


func _shape(i: int) -> Shape3D:
	return (hitboxes[i].get_child(0) as CollisionShape3D).shape
