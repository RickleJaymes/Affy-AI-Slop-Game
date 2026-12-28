## Legs, hips and chest on the move and at rest. Feet follow a path, take the weight at the speed of the
## ground so they don't slide, and roll from heel to toe; knees and ankles are solved to fit (two-bone IK).
class_name Gait
extends RefCounted

const ANKLE := 0.085                 ## height of the ankle above the sole
const BALL := 0.125                  ## from the ankle forward to the ball of the foot
const STRIDE := 0.84                 ## most ground a foot covers while it carries weight; more and the leg is too short for it
const SINK := 0.06                   ## most the hips go down for it; past that the foot comes off the ground
const STEP_TURN := 0.75              ## standing: how far the body turns before the feet follow

var style := MotionStyle.new()
var phase := 0.0                     ## 0..TAU, the left foot touches down at 0 and the right one at PI
var hips := Transform3D.IDENTITY     ## relative to where they are at rest
var chest := Vector3.ZERO            ## added to pitch, yaw and roll of the upper body
var head := Vector3.ZERO
var knees: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var thighs: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var feet: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var landed := false                  ## a foot touched down in this step
var leg_yaw := 0.0                   ## hips turned toward the direction of travel
var jog := 0.0                       ## 0 walking, 1 both feet leave the ground
var sprint := 0.0

var _joints: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _upper := 0.44
var _lower := 0.375
var _time := 0.0
var _dice := RandomNumberGenerator.new()      # its own, so looks never change how a fight goes
var _way := 0.0                      # where the feet are going, seen from the body
var _held_share := 0.6               # of a stride that a foot carries
var _back := false                   # walking backwards
var _bank := 0.0                     # leaning into a turn
var _yaw_before := 0.0
var _going := 0.0                    # 0 standing, 1 walking or faster
var _run := 0.0
var _air := 0.0
var _dip := Vector2.ZERO             # spring of the knees after a landing
var _push := Vector2.ZERO            # leaning into speeding up and stopping, x right and y back
var _speed_before := Vector2.ZERO
var _planted := 0.0                  # standing: world yaw of the feet
var _pivot := 0.0                    # 1..0 while they catch up
var _pivot_from := 0.0
var _weight := 0.0                   # -1 left leg .. 1 right leg
var _weight_goal := 1.0
var _next_shift := 2.0
var _dart := Vector2.ZERO
var _dart_goal := Vector2.ZERO
var _next_dart := 1.0


func fit(body: CharacterBody) -> void:
	_joints = [body.offset("thigh_l"), body.offset("thigh_r")]
	_upper = absf(body.joints.shin.y)
	_lower = absf(body.joints.foot.y) if body.joints.has("foot") else _upper - 0.065


## `velocity` in the space of the model (forward -Z), `yaw` its heading in the world, `calm` 0 while aiming.
func advance(delta: float, velocity: Vector3, yaw: float, cadence: float, crouch: float, floor: bool, calm: float) -> void:
	_time += delta
	var speed := Vector2(velocity.x, velocity.z).length()
	_going = lerpf(_going, clampf((speed - 0.15) / 0.9, 0.0, 1.0), 1.0 - exp(-12.0 * delta))
	_run = lerpf(_run, clampf(speed / 6.0, 0.0, 1.0), 1.0 - exp(-10.0 * delta))
	_air = lerpf(_air, 0.0 if floor else 1.0, 1.0 - exp((-13.0 if not floor else -22.0) * delta))
	_dip = Spring.step(_dip.x, _dip.y, 210.0, 19.0, delta)
	jog = lerpf(jog, smoothstep(1.9, 3.0, speed) * (1.0 - crouch), 1.0 - exp(-9.0 * delta))
	sprint = lerpf(sprint, smoothstep(3.5, 5.6, speed) * (1.0 - crouch), 1.0 - exp(-7.0 * delta))
	var round_the_corner := clampf(wrapf(yaw - _yaw_before, -PI, PI) / maxf(delta, 0.001), -4.0, 4.0) * speed * 0.012
	_yaw_before = yaw
	_bank = lerpf(_bank, round_the_corner if floor else 0.0, 1.0 - exp(-7.0 * delta))
	_step(delta, velocity, speed, cadence * style.cadence, floor)
	_lean(delta, velocity)
	_fidget(delta, calm)
	var both := _stand(delta, yaw, speed, crouch)
	_held_share = _contact(maxf(speed, 0.3), cadence * style.cadence, crouch).x
	for i in 2:
		both[i] = _blend(both[i], _stride(i, speed, cadence * style.cadence, crouch), _going)
		both[i] = _blend(both[i], _flight(i, velocity.y), _air)
	_carry(both, crouch, calm)


## Knees give way when the feet hit the ground.
func land(speed: float) -> void:
	_dip.y -= clampf(speed, 0.0, 12.0) * 0.32


## Strides a second (left and right are one) somebody takes at that speed. Longer steps first, then quicker ones.
static func cadence_for(speed: float, crouch := 0.0) -> float:
	var easy := lerpf(0.52 + 0.3 * speed, 1.2 + 0.055 * speed, smoothstep(1.6, 3.0, speed))
	return lerpf(easy, 0.62 + 0.36 * speed, crouch)


func stride_length(speed: float, cadence: float) -> float:
	return speed / maxf(cadence, 0.1)


# ---------------------------------------------------------------- feet: [position from under the hips, pitch, yaw]

func _step(delta: float, velocity: Vector3, speed: float, cadence: float, floor: bool) -> void:
	var turn := atan2(-velocity.x, -velocity.z) if speed > 0.4 else 0.0
	_back = absf(turn) > PI * (0.5 if _back else 0.64)      # rather walk backwards than turn the legs around
	if _back:
		turn = wrapf(turn - PI, -PI, PI)
	_way = lerp_angle(_way, turn, 1.0 - exp(-11.0 * delta))
	leg_yaw = lerp_angle(leg_yaw, clampf(turn * 0.62, -0.9, 0.9), 1.0 - exp(-9.0 * delta))
	if _going < 0.08 and speed > 0.4:                # whoever sets off lifts a foot at once
		phase = PI * 1.3 if phase > PI else PI * 0.3
	var before := phase
	phase = wrapf(phase + (-1.0 if _back else 1.0) * TAU * cadence * minf(speed, 1.0) * delta, 0.0, TAU)
	landed = speed > 0.5 and floor and (before < PI) != (phase < PI)


## Share of a stride one foot is on the ground, and how much ground that is.
func _contact(speed: float, cadence: float, crouch: float) -> Vector2:
	var length := stride_length(speed, cadence)
	var ground := minf(STRIDE * lerpf(1.0, 0.74, crouch), length * lerpf(0.6, 0.38, jog))
	return Vector2(clampf(ground / maxf(length, 0.01), 0.05, 0.75), ground)


## One foot of the stride: on the ground, moving back under the body at the speed of the ground, then peeled off,
## folded up behind (the faster the higher), and reaching ahead again.
func _stride(i: int, speed: float, cadence: float, crouch: float) -> Array:
	var p := wrapf(phase / TAU + (0.0 if i == 0 else 0.5), 0.0, 1.0)
	var spare := 1.0 - style.limp * float(i == 1)
	var contact := _contact(speed, cadence, crouch)
	var share := contact.x
	var ground := contact.y
	var front := ground * lerpf(lerpf(0.5, 0.4, jog), 0.62, crouch) * lerpf(1.0, spare, 0.5)
	var back := front - ground
	# The heel first when walking, the middle of the foot when running, the toes when creeping.
	var touch := lerpf(lerpf(0.34, 0.06, jog), -0.22, crouch) * minf(style.lift, 1.0)
	var toe_off := lerpf(lerpf(0.72, 0.95, jog), 0.6, crouch) * minf(style.lift, 1.1)
	var z: float
	var y := 0.0
	var pitch: float
	if p < share:
		var t := p / share
		z = lerpf(front, back, t)
		var peel := smoothstep(lerpf(0.55, 0.45, jog), 1.0, t)
		pitch = touch * (1.0 - smoothstep(0.0, 0.22, t)) - toe_off * peel
		y = _heel(pitch)
		z += _rolled(pitch)
	else:
		var t := (p - share) / (1.0 - share)
		# Leaves and lands at the speed of the ground, so nothing jerks.
		var drag := -ground * (1.0 - share) / share
		z = _hermite(back + _rolled(-toe_off), front, drag * 0.55, drag * 0.4, t)
		var whip := lerpf(0.1, 0.75, jog)                       # the sole shows behind a runner
		pitch = -toe_off - whip * sin(PI * minf(t * 1.7, 1.0)) if t < 0.3 else lerpf(-toe_off - whip * sin(PI * 0.51), touch, smoothstep(0.3, 0.9, t))
		var kick := (lerpf(lerpf(0.07, 0.2, jog), 0.36, sprint) + crouch * 0.05) * style.lift * spare
		y = lerpf(_heel(-toe_off), _heel(touch), smoothstep(0.0, 0.8, t)) + kick * pow(sin(PI * pow(t, 0.72)), 1.25)
	var side := -1.0 if i == 0 else 1.0
	var beside := Basis(Vector3.UP, leg_yaw) * Vector3(side * lerpf(style.track, style.track * 0.6, jog) * (1.0 + crouch * 0.5), 0, 0)
	return [beside + Basis(Vector3.UP, _way) * Vector3(0, 0, -z) + Vector3(0, y, 0), pitch, leg_yaw - side * style.toes_out * lerpf(0.6, 0.3, jog)]


## How far the ankle gets ahead while the heel comes up: the ball of the foot is what stays put.
static func _rolled(pitch: float) -> float:
	return BALL * (1.0 - cos(pitch)) if pitch < 0.0 else 0.0


static func _hermite(a: float, b: float, va: float, vb: float, t: float) -> float:
	var t2 := t * t
	var t3 := t2 * t
	return (2.0 * t3 - 3.0 * t2 + 1.0) * a + (t3 - 2.0 * t2 + t) * va + (3.0 * t2 - 2.0 * t3) * b + (t3 - t2) * vb


## Height of the ankle over its lowest point while the foot stands on its ball or heel.
static func _heel(pitch: float) -> float:
	return BALL * sin(-pitch) if pitch < 0.0 else 0.035 * sin(pitch)


## Both feet of somebody standing. They stay where they are while the body turns and then step after it.
func _stand(delta: float, yaw: float, speed: float, crouch: float) -> Array:
	var off := wrapf(_planted - yaw, -PI, PI)
	if speed > 0.4 or _air > 0.5 or absf(off) > 2.0:
		_planted = yaw
		_pivot = 0.0
		off = 0.0
	if _pivot > 0.0:
		_pivot = maxf(_pivot - delta * 3.0, 0.0)
	elif absf(off) > STEP_TURN:
		_pivot = 1.0
		_pivot_from = _planted
	var out := []
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		# The foot on the inside of the turn goes first.
		var first := (off > 0.0) == (i == 1)
		var t := clampf((1.0 - _pivot) * 1.8 - (0.0 if first else 0.8), 0.0, 1.0) if _pivot > 0.0 else 0.0
		var foot_yaw := lerp_angle(wrapf(_pivot_from - yaw, -PI, PI), 0.0, smoothstep(0.0, 1.0, t)) if _pivot > 0.0 else off
		var from := Vector3(side * lerpf(style.stance, style.stance + 0.03, crouch), 0, 0)
		# Low down one foot goes ahead and the other stands on its toes.
		from.z = (-0.17 if i == 0 else 0.2) * crouch - side * 0.02
		var pitch := -0.75 * crouch * float(i == 1)
		var at := Basis(Vector3.UP, foot_yaw) * from
		at.y = sin(PI * t) * 0.075 + _heel(pitch)
		out.append([at, pitch, foot_yaw - side * style.toes_out])
	if _pivot > 0.0 and _pivot < delta * 3.0:        # both have stepped
		_planted = yaw
	return out


## Knees up after the jump, legs reaching for the ground on the way down.
func _flight(i: int, rising: float) -> Array:
	var up := smoothstep(-3.0, 3.0, rising)
	var tucked := [Vector3(-0.09, 0.3, -0.24), -0.25, 0.0] if i == 0 else [Vector3(0.09, 0.2, 0.3), -0.95, 0.0]
	var reaching := [Vector3(-0.12, 0.1, -0.14), 0.12, 0.0] if i == 0 else [Vector3(0.12, 0.12, 0.1), -0.35, 0.0]
	return _blend(reaching, tucked, up)


static func _blend(a: Array, b: Array, t: float) -> Array:
	return [(a[0] as Vector3).lerp(b[0], t), lerpf(a[1], b[1], t), lerp_angle(a[2], b[2], t)]


# ---------------------------------------------------------------- body

## Hips over the feet that carry them, chest against the hips, then the legs to fit.
func _carry(foot: Array, crouch: float, calm: float) -> void:
	var move := _going * (1.0 - _air)
	var idle := (1.0 - _going) * (1.0 - _air) * (1.0 - crouch)
	var loose := lerpf(0.35, 1.0, calm)
	var breathe := sin(_time * 1.7 * style.breath)
	# The middle of the time a foot carries: a walker is highest there, a runner lowest.
	var mid := PI * _held_share
	var step := cos(phase - mid)                            # 1 = left foot carries the weight
	var beat := cos((phase - mid) * 2.0)
	var roll := -step * style.sway * lerpf(1.0, 0.75, jog) * move * loose + _weight * style.shift * 1.6 * idle - _bank * 0.5
	var yaw := -cos(phase) * style.twist * lerpf(0.9, 1.35, jog) * move * loose
	var pos := Vector3(-step * lerpf(0.024, 0.01, jog) * move + _weight * style.shift * idle - _bank * 0.35, 0, 0)
	pos.y = -style.knees - crouch * lerpf(0.38, 0.3, _going) + beat * lerpf(0.016, -0.034 - 0.012 * sprint, jog) * style.bounce * move * (1.0 - crouch * 0.6) \
			+ _dip.x + breathe * 0.004 - (0.03 * jog + 0.012 * sprint) * move
	pos.y -= absf(step) * style.limp * 0.05 * move * float(step < 0.0)
	pos.z = crouch * 0.03 - _push.y * 0.03
	hips = Transform3D(Basis.from_euler(Vector3(-0.05 * jog - 0.06 * sprint, leg_yaw + yaw, roll)), pos)
	# Down far enough for both feet.
	var low := 0.0
	for i in 2:
		var joint := hips * _joints[i]
		var ankle: Vector3 = _ankle(foot[i])
		var flat := Vector2(joint.x - ankle.x, joint.z - ankle.z).length()
		var most := (_upper + _lower) * 0.994
		var highest := ankle.y + sqrt(maxf(most * most - flat * flat, 0.04))
		low = maxf(low, joint.y - highest)
	hips.origin.y -= SINK * tanh(low / SINK) * (1.0 - _air)
	for i in 2:
		_leg(i, foot[i])
	# Chest: turns against the hips, rolls with a swagger, breathes.
	# The shoulders follow the arms a little late, and the back gives with every landing.
	chest = Vector3(breathe * 0.012 * (1.0 + style.nerves) - style.hunch * (1.0 - 0.5 * _run) + beat * lerpf(0.008, 0.028, jog) * move, 0, -roll * 0.85 - step * style.swagger * move - _bank * 0.7)
	chest.y = -yaw + cos(phase - 0.25) * (lerpf(0.09, 0.2, jog) + style.swagger * 0.7) * move
	chest += Vector3(_push.y * 0.09, 0, -_push.x * 0.05)
	chest *= Vector3(1, loose, loose)
	# Whatever the body does, the eyes stay level.
	head = Vector3(style.hunch * 0.75 - style.chin + _dart.y - beat * lerpf(0.006, 0.022, jog) * move, _dart.x - chest.y * 0.8, style.tilt * idle - chest.z * 0.7) * calm


func _ankle(foot: Array) -> Vector3:
	return (foot[0] as Vector3) + Vector3(0, ANKLE - REST, 0)


## Height of the hips at rest; everything here is measured from there.
const REST := 0.95


## Thigh, knee and ankle for a foot. Knees point where the toes point.
func _leg(i: int, foot: Array) -> void:
	var to: Vector3 = hips.affine_inverse() * _ankle(foot) - _joints[i]
	var far := clampf(to.length(), 0.25, (_upper + _lower) * 0.998)
	var dir := to.normalized()
	var ahead := hips.basis.inverse() * (Basis(Vector3.UP, foot[2]) * Vector3.FORWARD)
	var x := dir.cross(ahead).normalized()
	var bend := acos(clampf((_upper * _upper + far * far - _lower * _lower) / (2.0 * _upper * far), -1.0, 1.0))
	var u := dir.rotated(x, bend)
	var f := (dir * far - u * _upper).normalized()
	thighs[i] = Basis(x, -u, x.cross(-u)).get_rotation_quaternion()
	knees[i] = Quaternion(Vector3.RIGHT, -u.angle_to(f))
	var sole := Basis.from_euler(Vector3(foot[1], foot[2], 0.0)).get_rotation_quaternion()
	feet[i] = (hips.basis.get_rotation_quaternion() * thighs[i] * knees[i]).inverse() * sole


## Into the direction of getting faster, against that of stopping.
func _lean(delta: float, velocity: Vector3) -> void:
	var now := Vector2(velocity.x, velocity.z)
	var gain := ((now - _speed_before) / maxf(delta, 0.001)).limit_length(30.0) * 0.12
	_speed_before = now
	_push = _push.lerp(gain, 1.0 - exp(-7.0 * delta))


## Weight from one leg to the other, looks around.
func _fidget(delta: float, calm: float) -> void:
	_next_shift -= delta
	if _next_shift <= 0.0:
		_next_shift = style.shift_every * _dice.randf_range(0.6, 1.4)
		_weight_goal = -signf(_weight_goal) * _dice.randf_range(0.6, 1.0)
	_weight = lerpf(_weight, _weight_goal * calm, 1.0 - exp(-2.2 * delta))
	_next_dart -= delta
	if _next_dart <= 0.0:
		_next_dart = lerpf(_dice.randf_range(2.5, 6.0), _dice.randf_range(0.35, 1.6), style.nerves)
		_dart_goal = Vector2(_dice.randf_range(-0.5, 0.5), _dice.randf_range(-0.08, 0.08)) if _dice.randf() < 0.55 else Vector2.ZERO
	_dart = _dart.lerp(_dart_goal * (1.0 - _going * 0.7) * calm, 1.0 - exp(-lerpf(2.6, 11.0, style.nerves) * delta))
