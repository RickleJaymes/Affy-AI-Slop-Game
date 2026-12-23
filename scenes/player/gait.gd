## Legs, hips and chest on the move and at rest. Feet follow a path, take the weight at the speed of the
## ground so they don't slide, and roll from heel to toe; knees and ankles are solved to fit (two-bone IK).
class_name Gait
extends RefCounted

const ANKLE := 0.085                 ## height of the ankle above the sole
const BALL := 0.125                  ## from the ankle forward to the ball of the foot
const STRIDE := 0.92                 ## most ground a foot covers while it carries weight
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
var leg_yaw := 0.0                   ## legs turned toward the direction of travel

var _joints: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _upper := 0.44
var _lower := 0.375
var _time := 0.0
var _dice := RandomNumberGenerator.new()      # its own, so looks never change how a fight goes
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
	_step(delta, velocity, speed, cadence * style.cadence, floor)
	_lean(delta, velocity)
	_fidget(delta, calm)
	var both := _stand(delta, yaw, speed, crouch)
	for i in 2:
		both[i] = _blend(both[i], _stride(i, speed, cadence * style.cadence, crouch), _going)
		both[i] = _blend(both[i], _flight(i, velocity.y), _air)
	_carry(both, crouch, calm)


## Knees give way when the feet hit the ground.
func land(speed: float) -> void:
	_dip.y -= clampf(speed, 0.0, 12.0) * 0.32


func stride_length(speed: float, cadence: float) -> float:
	return speed / maxf(cadence, 0.1)


# ---------------------------------------------------------------- feet: [position from under the hips, pitch, yaw]

func _step(delta: float, velocity: Vector3, speed: float, cadence: float, floor: bool) -> void:
	var turn := atan2(-velocity.x, -velocity.z) if speed > 0.4 else 0.0
	var direction := 1.0
	if absf(turn) > PI * 0.55:                       # rather walk backwards than turn the legs around
		turn = wrapf(turn - PI, -PI, PI)
		direction = -1.0
	leg_yaw = lerp_angle(leg_yaw, clampf(turn, -1.0, 1.0), 1.0 - exp(-9.0 * delta))
	var before := phase
	phase = wrapf(phase + direction * TAU * cadence * minf(speed, 1.0) * delta, 0.0, TAU)
	landed = speed > 0.5 and floor and (before < PI) != (phase < PI)


## One foot of the walk cycle: on the ground, moving back under the body, then swinging forward again.
func _stride(i: int, speed: float, cadence: float, crouch: float) -> Array:
	var p := wrapf(phase / TAU + (0.0 if i == 0 else 0.5), 0.0, 1.0)
	var spare := 1.0 - style.limp * float(i == 1)
	var length := stride_length(speed, cadence)
	var ground := minf(STRIDE * lerpf(1.0, 0.72, crouch), length * 0.62)
	var share := ground / maxf(length, 0.01)
	var front := ground * lerpf(lerpf(0.46, 0.36, _run), 0.7, crouch) * spare       # low down the feet stay ahead, or the knee hits the ground
	var back := front - ground
	var toe_up := 0.3 * (1.0 - _run * 0.45) * minf(style.lift, 1.0)
	var toe_off := lerpf(0.75, 1.15, _run) * minf(style.lift, 1.1) * (1.0 - crouch * 0.35)
	var z: float
	var y := 0.0
	var pitch: float
	if p < share:
		var t := p / share
		z = lerpf(front, back, t)
		var peel := smoothstep(0.52, 1.0, t)
		pitch = toe_up * (1.0 - smoothstep(0.0, 0.2, t)) - toe_off * peel
		y = _heel(pitch)
	else:
		var t := (p - share) / (1.0 - share)
		z = lerpf(back, front, smoothstep(0.0, 1.0, t) * 0.75 + t * 0.25)
		pitch = lerpf(-toe_off, toe_up, smoothstep(0.0, 0.85, t))
		var kick := lerpf(0.075, 0.36, _run * _run) * style.lift * spare
		y = _heel(pitch) * (1.0 - smoothstep(0.0, 0.7, t)) + kick * pow(sin(PI * pow(t, 0.8)), 1.3)
	var side := -1.0 if i == 0 else 1.0
	return [Vector3(side * lerpf(style.track, style.track * 0.75, _run), y, -z), pitch, leg_yaw - side * style.toes_out * 0.5]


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
	var step := cos(phase - 0.6)                            # 1 = left foot carries the weight
	var beat := cos(phase * 2.0 - 1.5)                      # 1 = middle of a step
	var roll := -step * style.sway * move * loose + _weight * style.shift * 1.6 * idle
	var yaw := -cos(phase) * style.twist * move * loose
	var pos := Vector3(-step * 0.022 * move + _weight * style.shift * idle, 0, 0)
	pos.y = -style.knees - crouch * lerpf(0.38, 0.27, _going) - beat * lerpf(-0.008, 0.034, _run) * style.bounce * move + _dip.x + breathe * 0.004 - 0.012 * _run
	pos.y -= absf(step) * style.limp * 0.05 * move * float(step < 0.0)
	pos.z = crouch * 0.03
	hips = Transform3D(Basis.from_euler(Vector3(0, leg_yaw + yaw, roll)), pos)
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
	chest = Vector3(breathe * 0.012 * (1.0 + style.nerves) - style.hunch * (1.0 - 0.5 * _run), -yaw * 1.7, -roll * 0.85 - step * style.swagger * move)
	chest.y += cos(phase) * style.swagger * 0.7 * move
	chest += Vector3(_push.y * 0.05, 0, -_push.x * 0.035)
	chest *= Vector3(1, loose, loose)
	head = Vector3(style.hunch * 0.75 - style.chin + _dart.y, _dart.x - chest.y * 0.8, style.tilt * idle - chest.z * 0.7) * calm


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
