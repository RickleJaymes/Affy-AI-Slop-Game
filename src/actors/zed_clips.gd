## How the dead move: every move is worked out once when the game starts and kept as an ordinary animation, so forty of them
## cost the engine next to nothing. Poses are given as where hips, hands and feet are; the joints follow.
class_name ZedClips

enum {HIPS, CHEST, HEAD, ARM_L, FORE_L, HAND_L, ARM_R, FORE_R, HAND_R, THIGH_L, SHIN_L, FOOT_L, THIGH_R, SHIN_R, FOOT_R}

## name -> [seconds, loops]. For walks and runs the seconds are those at the speed in PACE.
const CLIPS := {
	&"idle0": [4.0, true], &"idle1": [5.0, true], &"idle2": [3.4, true], &"feed": [1.3, true], &"sit": [5.0, true], &"lie": [4.0, true],
	&"walk0": [1.5, true], &"walk1": [1.8, true], &"walk2": [1.3, true], &"run0": [0.56, true], &"run1": [0.52, true], &"run2": [0.6, true], &"run3": [0.54, true],
	&"swipe_r": [0.62, false], &"swipe_l": [0.62, false], &"both": [0.7, false], &"stag_l": [0.5, false], &"stag_r": [0.5, false], &"stag_b": [0.62, false], &"stag_leg": [0.7, false],
	&"fall_b": [0.75, false], &"fall_f": [0.7, false], &"fall_s": [0.8, false], &"crumple": [0.6, false], &"thrown": [0.8, false], &"up_b": [1.3, false], &"up_f": [1.1, false],
	&"climb": [1.0, false], &"vault": [0.6, false], &"drop": [0.6, false], &"bash": [0.7, true], &"crawl": [1.1, true], &"burn": [0.5, true],
	&"stand": [4.0, true], &"jog": [0.62, true], &"pounce": [0.5, false], &"maul": [0.6, true],
	&"tow_wind": [1.1, false], &"tow_throw": [0.4, false], &"tow_pull": [0.9, true],
	&"carry": [1.5, true], &"carry_idle": [3.0, true], &"heave": [1.5, false], &"cart": [0.5, true], &"cart_rear": [1.1, false], &"cart_idle": [3.0, true], &"dazed": [1.6, true],
	&"bell_walk": [1.7, true], &"ring": [1.35, true], &"plates": [1.3, true], &"plates_idle": [3.5, true], &"ram": [0.9, false],
	&"carl_idle": [3.6, true], &"carl_run": [0.78, true], &"carl_roar": [1.6, false], &"carl_punch": [0.9, false], &"carl_slam": [1.5, false],
	&"watch": [7.0, true], &"watch_walk": [1.3, true],
}
## metres a second a clip is made for
const PACE := {&"walk0": 0.9, &"walk1": 0.7, &"walk2": 1.1, &"run0": 5.4, &"run1": 5.4, &"run2": 5.0, &"run3": 5.4, &"crawl": 1.0, &"burn": 4.5, &"jog": 5.6, &"carry": 1.4, &"cart": 9.5, &"bell_walk": 1.1, &"plates": 2.1, &"carl_run": 5.2, &"watch_walk": 1.3}
const STEP := 1.0 / 20.0

static var _lib: AnimationLibrary


static func library() -> AnimationLibrary:
	if _lib == null:
		_lib = AnimationLibrary.new()
		for name: StringName in CLIPS:
			_lib.add_animation(name, _bake(name))
	return _lib


static func _bake(name: StringName) -> Animation:
	var a := Animation.new()
	var long: float = CLIPS[name][0]
	a.length = long
	a.loop_mode = Animation.LOOP_LINEAR if CLIPS[name][1] else Animation.LOOP_NONE
	for b in 15:
		a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(b, NodePath("Sk:" + People.NAMES[b]))
	a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(15, NodePath("Sk:hips"))
	var n := maxi(int(ceilf(long / (STEP if long < 2.0 else STEP * 2.5))), 8)
	var before: Array[Quaternion] = []
	for i in n + 1:
		var t := long * i / n
		var u := float(i) / n
		if CLIPS[name][1] and i == n:
			u = 0.0
		var pose := _solve(_pose(name, u))
		for b in 15:
			var q: Quaternion = pose[b]
			if i > 0 and before[b].dot(q) < 0.0:
				q = -q
			if i == 0:
				before.append(q)
			before[b] = q
			a.rotation_track_insert_key(b, t, q)
		a.position_track_insert_key(15, t, pose[15])
	return a


## Joints from a pose: fifteen turns against their parents, and where the hips are.
static func _solve(p: Dictionary) -> Array:
	var g: Array[Basis] = []
	g.resize(15)
	var hips: Vector3 = p.hips
	g[HIPS] = Basis.from_euler(p.hips_turn)
	g[CHEST] = Basis.from_euler(p.chest)
	g[HEAD] = g[CHEST] * Basis.from_euler(p.head)
	var chest_at := hips + g[HIPS] * (People.JOINT[CHEST] - People.JOINT[HIPS])
	for i in 2:
		var x := -1.0 if i == 0 else 1.0
		var hip := hips + g[HIPS] * (People.JOINT[THIGH_L + i * 3] - People.JOINT[HIPS])
		var knee: Vector3 = p.get("knee", Vector3(x * 0.14, 0, -1))
		_limb(g, THIGH_L + i * 3, hip, p.feet[i], Body.THIGH, Body.SHIN, (g[HIPS] * knee).normalized(), true)
		g[FOOT_L + i * 3] = Basis(Vector3.UP, -x * 0.14) * Basis(Vector3.RIGHT, p.toes[i])
		var sh := chest_at + g[CHEST] * (People.JOINT[ARM_L + i * 3] - People.JOINT[CHEST])
		var hand: Vector3 = p.hands[i]
		var to := sh + (g[CHEST] * hand if p.get("arms_with_chest", true) else hand)
		var pole: Vector3 = p.get("elbow", Vector3(0.5, -0.55, 0.65))
		_limb(g, ARM_L + i * 3, sh, to, Body.UPPER, Body.FORE, (g[CHEST] * Vector3(pole.x * x, pole.y, pole.z)).normalized(), false)
		g[HAND_L + i * 3] = g[FORE_L + i * 3] * Basis(Vector3.RIGHT, p.wrists[i])
	var out := []
	var whole := Transform3D(Basis.from_euler(p.turn), p.shift)
	for b in 15:
		var parent: int = People.PARENT[b]
		var local := whole.basis * g[b] if parent < 0 else g[parent].inverse() * g[b]
		out.append(local.orthonormalized().get_rotation_quaternion())
	out.append(whole * hips)
	return out


static func _limb(g: Array[Basis], first: int, from: Vector3, to: Vector3, a: float, b: float, pole: Vector3, knee: bool) -> void:
	var d := to - from
	var len := clampf(d.length(), 0.1, a + b - 0.004)
	var dir := d.normalized() if d.length_squared() > 1e-6 else Vector3.DOWN
	var bend := acos(clampf((a * a + len * len - b * b) / (2.0 * a * len), -1.0, 1.0))
	var side := pole - dir * pole.dot(dir)
	side = side.normalized() if side.length_squared() > 1e-6 else Vector3.FORWARD
	var mid := from + (dir * cos(bend) + side * sin(bend)) * a
	var end := from + dir * len
	g[first] = Body._aim((mid - from).normalized(), side if knee else -side)
	g[first + 1] = Body._aim((end - mid).normalized(), side if knee else -side)


static func _still() -> Dictionary:
	return {"hips": Vector3(0, 0.92, 0), "hips_turn": Vector3.ZERO, "chest": Vector3(-0.2, 0, 0), "head": Vector3(0.1, 0, 0), "feet": [Vector3(-0.12, Body.ANKLE, 0.04), Vector3(0.12, Body.ANKLE, -0.06)], "toes": [0.0, 0.0],
		"hands": [Vector3(-0.05, -0.51, -0.08), Vector3(0.05, -0.51, -0.06)], "wrists": [0.2, 0.2], "turn": Vector3.ZERO, "shift": Vector3.ZERO}


## Legs of anything that walks. `stance` = share of the time a foot is down.
static func _gait(p: Dictionary, u: float, stride: float, stance: float, lift: float, wide := 0.11, limp := 0.0) -> void:
	var feet := []
	var toes := []
	for i in 2:
		var x := -1.0 if i == 0 else 1.0
		var q := fposmod(u + (0.0 if i == 0 else 0.5 + limp * 0.1), 1.0)
		var along := 0.0
		var up := 0.0
		var toe := 0.0
		if q < stance:
			along = lerpf(0.5, -0.5, q / stance)
			toe = -maxf(0.0, q / stance - 0.55) * 1.3
		else:
			var r := (q - stance) / (1.0 - stance)
			along = lerpf(-0.5, 0.5, smoothstep(0.0, 1.0, r))
			up = sin(r * PI)
			toe = lerpf(-0.85, 0.35, r)
		var k := 1.0 - (limp if i == 0 else 0.0)
		feet.append(Vector3(wide * x, Body.ANKLE + up * lift * k, -along * stride * stance * k))
		toes.append(toe)
	p.feet = feet
	p.toes = toes


static func _keys(keys: Array, u: float) -> Variant:
	var i := 0
	while i < keys.size() - 2 and u > keys[i + 1][0]:
		i += 1
	var t := smoothstep(0.0, 1.0, clampf((u - keys[i][0]) / maxf(keys[i + 1][0] - keys[i][0], 0.0001), 0.0, 1.0))
	return lerp(keys[i][1], keys[i + 1][1], t)


static func _pose(name: StringName, u: float) -> Dictionary:
	var p := _still()
	var w := sin(u * TAU)
	var c := cos(u * TAU)
	match name:
		&"idle0":                                   # sways, arms hang
			p.hips += Vector3(w * 0.03, -0.02, 0)
			p.chest = Vector3(-0.28 + c * 0.03, w * 0.1, w * 0.07)
			p.head = Vector3(-0.25 + c * 0.06, 0.15 * c, 0.28 + w * 0.05)
		&"idle1":                                   # looks at something that isn't there
			p.chest = Vector3(0.05, 0.25 * w, 0.1)
			p.head = Vector3(0.55 + 0.1 * c, 0.3 * w, -0.25)
			p.hands = [Vector3(-0.07, -0.5, -0.04), Vector3(0.1, -0.44 + 0.03 * w, -0.16)]
			p.hips.x += 0.02 * w
		&"idle2":                                   # twitches, hugging itself
			var tick: float = maxf(0.0, sin(u * TAU * 3.0)) * maxf(0.0, w)
			p.chest = Vector3(-0.42, 0.1 + tick * 0.25, 0.05)
			p.head = Vector3(-0.3, tick * 0.5, 0.1)
			p.hands = [Vector3(0.2, -0.3, -0.24), Vector3(-0.2, -0.27, -0.27)]
			p.hips.y -= 0.03
		&"feed":                                    # on its knees over somebody
			p.hips = Vector3(0, 0.47, 0.1)
			p.hips_turn = Vector3(-0.35, 0, 0)
			p.chest = Vector3(-1.0 + w * 0.12, w * 0.07, 0)
			p.head = Vector3(-0.15 + 0.2 * w, 0.12 * c, 0)
			p.feet = [Vector3(-0.17, 0.07, 0.52), Vector3(0.17, 0.07, 0.46)]
			p.toes = [-1.2, -1.2]
			p.hands = [Vector3(0.02, -0.34 + 0.05 * w, -0.3), Vector3(-0.02, -0.34 - 0.06 * w, -0.3)]
		&"sit":
			p.hips = Vector3(0, 0.13, 0.05)
			p.chest = Vector3(0.12, 0, 0.12 + 0.03 * w)
			p.head = Vector3(-0.5 + 0.04 * w, 0.1, 0.2)
			p.feet = [Vector3(-0.2, 0.09, -0.72), Vector3(0.15, 0.09, -0.55)]
			p.toes = [0.9, 0.5]
			p.hands = [Vector3(-0.12, -0.42, -0.08), Vector3(0.12, -0.42, -0.12)]
		&"lie":
			_lying(p, true)
			p.chest.y = 0.02 * w
		&"walk0", &"walk1", &"walk2":
			var k := int(String(name).right(1))
			_gait(p, u, [0.62, 0.55, 0.66][k], 0.62, [0.06, 0.04, 0.09][k], 0.12, [0.0, 0.45, 0.1][k])
			p.hips += Vector3(w * 0.045, -0.02 - absf(w) * 0.025, 0)
			p.hips_turn = Vector3(-0.05, w * 0.1, w * 0.05)
			p.chest = Vector3([-0.28, -0.4, -0.12][k], -w * 0.12, w * 0.08 + [0.05, 0.16, -0.06][k])
			p.head = Vector3([-0.1, 0.15, 0.3][k] + c * 0.05, 0.1 * w, [0.2, -0.3, 0.1][k])
			p.hands = [Vector3(-0.05, -0.5, -0.08 + w * 0.08), Vector3(0.05, -0.5, -0.08 - w * 0.08)]
			if k == 2:
				p.hands = [Vector3(0.0, -0.2 + 0.03 * w, -0.44), Vector3(0.05, -0.47, -0.05)]
		&"run0", &"run1", &"run2", &"run3", &"burn":
			var k := int(String(name).right(1)) if name != &"burn" else 2
			_gait(p, u, [2.9, 2.75, 2.9, 2.8][k], 0.36, [0.3, 0.26, 0.34, 0.22][k], 0.1, [0.0, 0.0, 0.0, 0.35][k])
			p.hips += Vector3(w * 0.02, 0.01 - absf(c) * 0.06 + 0.035, 0)
			p.hips_turn = Vector3(-0.2, w * 0.16, w * 0.04)
			p.chest = Vector3([-0.52, -0.68, -0.36, -0.58][k], -w * 0.28, w * 0.1)
			p.head = Vector3([0.42, 0.55, 0.3, 0.45][k], w * 0.12, [0.1, -0.15, 0.25, -0.3][k])
			match k:
				0:                                       # both arms after you
					p.hands = [Vector3(0.05, 0.0 + 0.06 * w, -0.47), Vector3(-0.05, 0.03 - 0.06 * w, -0.47)]
				1:                                       # flat out, arms thrown back and forth
					p.hands = [Vector3(-0.05, -0.34 + 0.14 * maxf(w, 0), 0.05 - 0.36 * w), Vector3(0.05, -0.34 + 0.14 * maxf(-w, 0), 0.05 + 0.36 * w)]
				2:                                       # arms all over the place
					p.hands = [Vector3(-0.3 + 0.1 * c, 0.14 + 0.24 * w, -0.2), Vector3(0.3 + 0.1 * w, 0.05 - 0.28 * c, -0.22)]
				3:                                       # one arm is done for, the other one isn't
					p.hands = [Vector3(-0.08, -0.5, 0.06 + 0.08 * w), Vector3(-0.06, 0.05 + 0.08 * c, -0.47)]
			if name == &"burn":
				p.head = Vector3(0.7, w * 0.4, 0.2)
		&"swipe_r", &"swipe_l":
			var s := 1.0 if name == &"swipe_r" else -1.0
			var hit: Vector3 = _keys([[0.0, Vector3(0.1, -0.2, -0.2)], [0.3, Vector3(0.3, 0.34, 0.06)], [0.5, Vector3(-0.1, 0.05, -0.5)], [0.68, Vector3(-0.4, -0.22, -0.28)], [1.0, Vector3(0.05, -0.3, -0.25)]], u)
			var yaw: float = _keys([[0.0, 0.0], [0.3, -0.55], [0.55, 0.5], [1.0, 0.0]], u)
			p.chest = Vector3(-0.35 - 0.25 * sin(u * PI), yaw * s, 0)
			p.head = Vector3(0.3, -yaw * s * 0.6, 0)
			p.hips.z = -0.1 * sin(u * PI)
			p.hips.y = 0.88
			var other := Vector3(-0.02, -0.12, -0.38)
			p.hands = [Vector3(-hit.x, hit.y, hit.z), Vector3(-other.x, other.y, other.z)] if s < 0 else [other, hit]
			p.feet = [Vector3(-0.13, 0.09, 0.2 if s > 0 else -0.25), Vector3(0.13, 0.09, -0.25 if s > 0 else 0.2)]
		&"both", &"bash":
			var y: float = _keys([[0.0, 0.0], [0.38, 1.0], [0.58, -0.2], [1.0, 0.0]], u)
			p.chest = Vector3(-0.3 + y * 0.35, 0.1 * w, 0)
			p.head = Vector3(0.25, 0, 0)
			p.hands = [Vector3(0.06, -0.02 + y * 0.45, -0.42 + y * 0.28), Vector3(-0.06, 0.02 + y * 0.42, -0.42 + y * 0.28)]
			p.feet = [Vector3(-0.14, 0.09, 0.18), Vector3(0.14, 0.09, -0.16)]
			p.hips = Vector3(0, 0.9, -0.03 - 0.05 * y)
		&"stag_l", &"stag_r", &"stag_b", &"stag_leg":
			var k: float = _keys([[0.0, 0.0], [0.18, 1.0], [0.45, 0.8], [1.0, 0.0]], u)
			var s := 1.0 if name == &"stag_l" else -1.0
			p.hands = [Vector3(-0.3, -0.15, -0.1), Vector3(0.3, -0.2, -0.05)]
			if name == &"stag_b":
				p.chest = Vector3(0.45 * k - 0.15, 0.2 * k, 0)
				p.head = Vector3(0.5 * k, 0.2 * k, 0)
				p.hips += Vector3(0, -0.06 * k, 0.16 * k)
				p.feet = [Vector3(-0.13, 0.09, 0.3 * k), Vector3(0.14, 0.09 + 0.08 * k, -0.2 * k)]
				p.hands = [Vector3(-0.35, 0.05, -0.25).lerp(Vector3(-0.05, -0.5, -0.1), 1.0 - k), Vector3(0.35, 0.1, -0.22).lerp(Vector3(0.05, -0.5, -0.1), 1.0 - k)]
			elif name == &"stag_leg":                  # one leg goes
				p.hips = Vector3(-0.1 * k, 0.92 - 0.4 * k, 0.02)
				p.chest = Vector3(-0.3 - 0.4 * k, 0.2 * k, 0.4 * k)
				p.head = Vector3(0.4, 0, 0)
				p.feet = [Vector3(-0.16, 0.1, 0.45 * k), Vector3(0.14, 0.09, -0.2)]
				p.toes = [-1.0 * k, 0.0]
				p.hands = [Vector3(-0.1, -0.5, -0.2), Vector3(0.3, -0.1, -0.2)]
			else:                                      # a shoulder is torn round
				p.chest = Vector3(-0.1, 0.85 * k * s, 0.2 * k * s)
				p.head = Vector3(0.1, -0.5 * k * s, 0.2 * s)
				p.hips += Vector3(0.05 * s * k, -0.05 * k, 0.08 * k)
				p.hands = [Vector3(-0.1 - 0.25 * k, -0.35 + 0.25 * k, -0.1 + 0.3 * k * s), Vector3(0.1 + 0.25 * k, -0.35 + 0.25 * k, -0.1 - 0.3 * k * s)]
				p.feet = [Vector3(-0.15, 0.09, 0.14 * k), Vector3(0.15, 0.09, 0.02)]
		&"fall_b", &"thrown", &"fall_s":
			var k := minf(u * (1.25 if name != &"thrown" else 1.5), 1.0)
			var e := k * k
			_lying(p, true, smoothstep(0.0, 1.0, k))
			var air := sin(k * PI)
			p.turn = Vector3(PI / 2 * minf(e * 1.05, 1.0), (1.7 * k if name == &"fall_s" else 0.0), 0)
			p.shift = Vector3(0, 0.13 * e + (0.5 * air if name == &"thrown" else 0.05 * air), (0.5 if name == &"thrown" else 0.25) * k)
			p.hands = [Vector3(-0.38, 0.2 * air - 0.2 * k, -0.35 * air + 0.05), Vector3(0.38, 0.35 * air - 0.05 * k, -0.3 * air + 0.05)]
			if k > 0.95:                               # settles
				p.shift.y += 0.03 * absf(sin((u - 0.8) * 20.0)) * (1.0 - u)
		&"fall_f":
			var k := minf(u * 1.3, 1.0)
			_lying(p, false, smoothstep(0.0, 1.0, k))
			p.turn = Vector3(-PI / 2 * k * k, 0, 0.1 * k)
			p.shift = Vector3(0, 0.15 * k * k, -0.3 * k)
		&"crumple":                                  # like somebody cut the strings
			var k := smoothstep(0.0, 1.0, minf(u * 1.35, 1.0))
			var side := smoothstep(0.35, 1.0, u)
			p.hips = Vector3(0.1 * side, lerpf(0.92, 0.16, k), 0.06)
			p.hips_turn = Vector3(0, 0, -0.9 * side)
			p.chest = Vector3(-0.5 * k, 0.1, -1.35 * side)
			p.head = Vector3(-0.5 * k, 0, -0.3 * side)
			p.feet = [Vector3(-0.2, 0.08, 0.3 * k), Vector3(0.16, 0.08, 0.42 * k)]
			p.toes = [-1.1 * k, -1.2 * k]
			p.hands = [Vector3(-0.1, -0.45, -0.1), Vector3(0.12, -0.45, -0.1)]
		&"up_b", &"up_f":
			var k := smoothstep(0.1, 0.95, u)
			var back := name == &"up_b"
			_lying(p, back, 1.0 - k)
			p.turn = Vector3((PI / 2 if back else -PI / 2) * (1.0 - smoothstep(0.0, 0.75, k)), 0, 0)
			p.shift = Vector3(0, 0.13 * (1.0 - k), (0.25 if back else -0.3) * (1.0 - k))
			p.hips.y = lerpf(p.hips.y, 0.5, sin(k * PI) * 0.75)
			p.chest = Vector3(-0.8 * sin(k * PI) - 0.15, 0.3 * sin(k * PI), 0)
			p.feet = [Vector3(-0.16, 0.09, lerpf(0.0, 0.28, sin(k * PI))), Vector3(0.14, 0.09, -0.1)]
			p.hands = [Vector3(-0.12, -0.48, -0.1), Vector3(0.14, -0.45, -0.18 * sin(k * PI) - 0.05)]
		&"climb":                                    # up the face of it, over the edge, and on
			var k := smoothstep(0.55, 0.9, u)
			p.chest = Vector3(lerpf(0.05, -0.9, k) + 0.1 * w, 0.15 * sin(u * TAU * 2.0), 0)
			p.head = Vector3(0.55 - 0.3 * k, 0, 0)
			p.hands = [Vector3(0.0, lerpf(0.5, -0.45, smoothstep(0.1, 0.85, u)), -0.24), Vector3(0.0, lerpf(0.5, -0.42, smoothstep(0.25, 0.95, u)), -0.26)]
			p.feet = [Vector3(-0.14, 0.25 + 0.2 * sin(u * TAU * 2.0), -0.12), Vector3(0.14, 0.25 - 0.2 * sin(u * TAU * 2.0) + 0.25 * k, -0.14)]
			p.toes = [-0.5, -0.5]
			p.hips = Vector3(0, 0.92 - 0.1 * k, 0.02)
		&"vault":
			var k := sin(u * PI)
			p.chest = Vector3(-0.5 - 0.7 * k, 0.2 * k, 0.3 * k)
			p.head = Vector3(0.6 * k + 0.2, 0, 0)
			p.hips = Vector3(0, 0.92 + 0.05 * k, 0)
			p.hands = [Vector3(0.05, -0.5, -0.2), Vector3(-0.1, -0.05, -0.45)]
			p.feet = [Vector3(-0.3 * k - 0.1, 0.09 + 0.5 * k, 0.25 - 0.4 * u), Vector3(0.12, 0.09 + 0.38 * k, -0.35 + 0.5 * u)]
			p.toes = [-0.8 * k, -0.4 * k]
		&"drop":
			var land := smoothstep(0.55, 0.75, u) * (1.0 - smoothstep(0.75, 1.0, u))
			p.hips.y -= 0.42 * land
			p.chest = Vector3(-0.2 - 0.9 * land, 0, 0)
			p.head = Vector3(0.5 * land, 0, 0)
			p.hands = [Vector3(-0.42, 0.22, -0.1).lerp(Vector3(-0.1, -0.5, -0.1), smoothstep(0.5, 0.8, u)), Vector3(0.42, 0.28, -0.05).lerp(Vector3(0.1, -0.5, -0.1), smoothstep(0.5, 0.8, u))]
			p.feet = [Vector3(-0.15, 0.09 + 0.2 * (1.0 - smoothstep(0.3, 0.6, u)), -0.1), Vector3(0.15, 0.09 + 0.1 * (1.0 - smoothstep(0.3, 0.6, u)), 0.15)]
		&"crawl":                                    # no legs to speak of, and it doesn't care
			_lying(p, false)
			p.turn = Vector3(-PI / 2 + 0.2, 0.1 * w, 0)
			p.shift = Vector3(0, 0.12, 0)
			p.chest = Vector3(0.35, 0, 0.2 * w)
			p.head = Vector3(0.9, 0.1 * w, 0)
			p.hands = [Vector3(-0.1, 0.18 + 0.28 * w, -0.12), Vector3(0.1, 0.18 - 0.28 * w, -0.12)]
			p.feet = [Vector3(-0.13, 0.12, 0.02), Vector3(0.16, 0.14, 0.05)]
		&"stand":                                    # exactly like one of us. Nearly
			p.hips.y = 0.95
			p.chest = Vector3(-0.02 + 0.01 * w, 0.03 * c, 0)
			p.head = Vector3(0.02, 0.0, 0.0)
			p.hands = [Vector3(-0.05, -0.51, -0.05), Vector3(0.05, -0.51, -0.05)]
		&"jog":                                      # runs like an athlete; that is what's wrong with it
			_gait(p, u, 2.6, 0.38, 0.3, 0.09)
			p.hips += Vector3(0, 0.01 - absf(c) * 0.05 + 0.03, 0)
			p.hips_turn = Vector3(-0.1, w * 0.12, 0)
			p.chest = Vector3(-0.2, -w * 0.2, 0)
			p.head = Vector3(0.18, w * 0.18, 0)
			p.hands = [Vector3(0.02, -0.26 + 0.1 * w, -0.1 - 0.26 * w), Vector3(-0.02, -0.26 - 0.1 * w, -0.1 + 0.26 * w)]
		&"pounce":
			var k := sin(minf(u * 1.2, 1.0) * PI * 0.5)
			p.chest = Vector3(-0.9 * k, 0, 0)
			p.head = Vector3(0.8 * k, 0, 0)
			p.hands = [Vector3(0.0, 0.25 * k, -0.48), Vector3(0.0, 0.25 * k, -0.48)]
			p.feet = [Vector3(-0.13, 0.3 * k + 0.09, 0.4 * k), Vector3(0.13, 0.2 * k + 0.09, 0.5 * k)]
			p.toes = [-1.0 * k, -1.0 * k]
		&"maul":                                     # on top of somebody
			p.hips = Vector3(0, 0.5, 0.25)
			p.hips_turn = Vector3(-0.4, 0, 0)
			p.chest = Vector3(-0.85, 0.25 * w, 0)
			p.head = Vector3(0.0 + 0.2 * c, 0, 0)
			p.feet = [Vector3(-0.3, 0.08, 0.5), Vector3(0.3, 0.08, 0.5)]
			p.toes = [-1.1, -1.1]
			p.hands = [Vector3(0.1, -0.2 + 0.3 * w, -0.35), Vector3(-0.1, -0.2 - 0.3 * w, -0.35)]
		&"tow_wind":                                 # the hook goes round and round
			var a := u * TAU * 3.0
			p.chest = Vector3(0.05, -0.35, 0.0)
			p.head = Vector3(0.0, 0.3, 0)
			p.hands = [Vector3(0.05, -0.3, -0.32), Vector3(0.24 + cos(a) * 0.1, 0.38, sin(a) * 0.16)]
			p.feet = [Vector3(-0.15, 0.09, -0.24), Vector3(0.16, 0.09, 0.24)]
		&"tow_throw":
			var k: float = _keys([[0.0, 0.0], [0.4, 1.0], [1.0, 0.8]], u)
			p.chest = Vector3(-0.35 * k, lerpf(-0.4, 0.5, k), 0)
			p.head = Vector3(0.2, -0.4 * k, 0)
			p.hands = [Vector3(-0.05, -0.35, -0.2), Vector3(0.24, 0.38, 0.1).lerp(Vector3(-0.05, 0.05, -0.54), k)]
			p.feet = [Vector3(-0.15, 0.09, -0.3), Vector3(0.16, 0.09, 0.24)]
		&"tow_pull":                                 # hand over hand
			p.chest = Vector3(0.22 + 0.08 * w, 0.2 * w, 0)
			p.head = Vector3(-0.15, -0.1 * w, 0)
			p.hips += Vector3(0, -0.12, 0.1)
			p.hands = [Vector3(0.1, -0.1, -0.32 - 0.16 * w), Vector3(-0.1, -0.1, -0.32 + 0.16 * w)]
			p.feet = [Vector3(-0.17, 0.09, -0.34), Vector3(0.18, 0.09, 0.2)]
		&"carry", &"carry_idle":
			if name == &"carry":
				_gait(p, u, 1.3, 0.6, 0.07, 0.15)
				p.hips += Vector3(w * 0.06, -0.04 - absf(w) * 0.03, 0)
			p.chest = Vector3(0.06 + 0.02 * c, -w * 0.06, w * 0.05)
			p.head = Vector3(-0.05, 0.1 * w, 0)
			p.hands = [Vector3(0.0, -0.27, -0.4), Vector3(0.0, -0.27, -0.4)]
		&"heave":                                    # up, hold it there, and over
			var at: Vector3 = _keys([[0.0, Vector3(0, -0.27, -0.4)], [0.35, Vector3(0, 0.46, -0.12)], [0.72, Vector3(0, 0.5, 0.02)], [0.82, Vector3(0, 0.25, -0.46)], [1.0, Vector3(0, -0.27, -0.4)]], u)
			p.chest = Vector3(_keys([[0.0, 0.0], [0.4, 0.2], [0.72, 0.38], [0.84, -0.6], [1.0, 0.0]], u), 0, 0.03 * sin(u * 40.0))
			p.head = Vector3(0.1, 0, 0)
			p.hands = [at, at]
			p.feet = [Vector3(-0.2, 0.09, 0.14), Vector3(0.2, 0.09, -0.2)]
		&"cart", &"cart_idle", &"cart_rear":
			if name == &"cart":
				_gait(p, u, 4.4, 0.34, 0.26, 0.11)
				p.hips += Vector3(0, -0.02 - absf(c) * 0.05, 0.12)
				p.hips_turn = Vector3(-0.3, 0.1 * w, 0)
				p.chest = Vector3(-0.72, -0.08 * w, 0)
				p.head = Vector3(0.62, 0.05 * w, 0.1 * w)
				p.hands = [Vector3(-0.02, -0.12, -0.5), Vector3(0.02, -0.12, -0.5)]
			elif name == &"cart_idle":
				p.chest = Vector3(-0.3, 0.05 * w, 0.05 * w)
				p.head = Vector3(0.1, 0.2 * w, 0.1)
				p.hands = [Vector3(-0.02, -0.34, -0.4), Vector3(0.02, -0.34, -0.4)]
			else:                                      # shakes it, stamps, here we go
				var k := smoothstep(0.0, 0.4, u) * (1.0 - smoothstep(0.85, 1.0, u))
				var shake := sin(u * TAU * 6.0)
				p.hips += Vector3(0, -0.14 * k, 0.24 * k)
				p.chest = Vector3(-0.5, 0.1 * shake * k, 0)
				p.head = Vector3(0.5, 0.15 * shake, 0)
				p.hands = [Vector3(-0.02, -0.22 + 0.04 * shake, -0.48), Vector3(0.02, -0.22 - 0.04 * shake, -0.48)]
				p.feet = [Vector3(-0.14, 0.09 + 0.14 * maxf(0.0, shake), 0.3), Vector3(0.14, 0.09, -0.05)]
		&"dazed":
			p.hips = Vector3(0.05 * w, 0.5, 0.05)
			p.chest = Vector3(-0.45 + 0.1 * w, 0.1 * c, 0.15 * w)
			p.head = Vector3(-0.2, 0.3 * c, 0.3 * w)
			p.feet = [Vector3(-0.15, 0.08, 0.42), Vector3(0.18, 0.09, -0.25)]
			p.toes = [-1.1, 0.0]
			p.hands = [Vector3(-0.1, -0.48, -0.15), Vector3(0.05, -0.1, -0.3)]
		&"bell_walk":
			_gait(p, u, 0.95, 0.62, 0.05, 0.1)
			p.hips += Vector3(0.03 * w, -0.02, 0)
			p.chest = Vector3(-0.06, 0.05 * w, 0.03 * w)
			p.head = Vector3(-0.25, 0, 0.06 * w)
			p.hands = [Vector3(0.12, -0.26, -0.34), Vector3(-0.06, -0.3, -0.36)]
		&"ring":                                     # both arms, the whole back in it
			var k: float = _keys([[0.0, 0.0], [0.35, 1.0], [0.55, -0.6], [0.8, 0.1], [1.0, 0.0]], u)
			p.chest = Vector3(-0.1 + 0.28 * k, 0.35 * k, 0.1 * k)
			p.head = Vector3(0.35, 0, 0)
			p.hands = [Vector3(0.14, 0.15 + 0.3 * k, -0.36), Vector3(-0.14, 0.12 + 0.34 * k, -0.34)]
			p.feet = [Vector3(-0.16, 0.09, -0.12), Vector3(0.16, 0.09, 0.16)]
		&"plates", &"plates_idle":
			if name == &"plates":
				_gait(p, u, 1.3, 0.6, 0.1, 0.19)
				p.hips += Vector3(0.07 * w, -0.1 - 0.05 * absf(w), 0)
			else:
				p.hips.y -= 0.08
				p.feet = [Vector3(-0.2, 0.09, 0.1), Vector3(0.2, 0.09, -0.12)]
			p.chest = Vector3(-0.22, 0.05 * w, 0.05 * w)
			p.head = Vector3(0.1, 0, 0)
			p.hands = [Vector3(0.12, -0.16, -0.36), Vector3(-0.12, -0.16, -0.36)]
		&"ram":
			var k: float = _keys([[0.0, 0.0], [0.45, 1.0], [0.6, -1.0], [1.0, 0.0]], u)
			p.chest = Vector3(-0.25 + 0.3 * k, 0.4 * k, 0)
			p.hips += Vector3(0, -0.14, 0.18 * k)
			p.hands = [Vector3(0.1, -0.1, -0.36 + 0.12 * k), Vector3(-0.1, -0.1, -0.38 + 0.12 * k)]
			p.feet = [Vector3(-0.2, 0.09, -0.3), Vector3(0.2, 0.09, 0.3)]
		&"carl_idle":
			p.chest = Vector3(-0.5 + 0.05 * w, 0, 0)
			p.head = Vector3(0.3, 0.2 * c, 0)
			p.hips.y -= 0.12
			p.hands = [Vector3(-0.16, -0.48, -0.2), Vector3(0.16, -0.48, -0.2 + 0.03 * w)]
			p.feet = [Vector3(-0.22, 0.09, 0.1), Vector3(0.22, 0.09, -0.14)]
		&"carl_run":                                  # knuckles first
			_gait(p, u, 3.6, 0.4, 0.22, 0.2)
			p.hips += Vector3(0.03 * w, -0.14 - absf(c) * 0.07, 0.05)
			p.hips_turn = Vector3(-0.3, 0.14 * w, 0)
			p.chest = Vector3(-1.0, -0.22 * w, 0.12 * w)
			p.head = Vector3(0.85, 0.12 * w, 0)
			p.hands = [Vector3(-0.15, -0.3 + 0.16 * w, -0.28 + 0.22 * w), Vector3(0.15, -0.3 - 0.16 * w, -0.28 - 0.22 * w)]
		&"carl_roar":
			var k: float = _keys([[0.0, 0.0], [0.3, 1.0], [0.8, 1.0], [1.0, 0.0]], u)
			p.chest = Vector3(lerpf(-0.5, 0.4, k), 0.05 * sin(u * 60.0) * k, 0)
			p.head = Vector3(0.5 * k, 0.04 * sin(u * 70.0), 0)
			p.hands = [Vector3(-0.16, -0.48, -0.2).lerp(Vector3(-0.45, -0.05, 0.1), k), Vector3(0.16, -0.48, -0.2).lerp(Vector3(0.45, -0.05, 0.1), k)]
			p.feet = [Vector3(-0.25, 0.09, 0.1), Vector3(0.25, 0.09, -0.1)]
			p.hips.y -= 0.1
		&"carl_punch":
			var hit: Vector3 = _keys([[0.0, Vector3(0.1, -0.4, -0.1)], [0.42, Vector3(0.38, 0.1, 0.36)], [0.56, Vector3(-0.25, 0.0, -0.5)], [0.75, Vector3(-0.42, -0.1, -0.2)], [1.0, Vector3(0.1, -0.4, -0.1)]], u)
			var yaw: float = _keys([[0.0, 0.0], [0.42, -0.8], [0.58, 0.8], [1.0, 0.0]], u)
			p.chest = Vector3(-0.6, yaw, 0)
			p.head = Vector3(0.4, -yaw * 0.6, 0)
			p.hands = [Vector3(-0.2, -0.3, -0.3), hit]
			p.feet = [Vector3(-0.22, 0.09, -0.3), Vector3(0.24, 0.09, 0.3)]
			p.hips.y -= 0.12
		&"carl_slam":
			var k: float = _keys([[0.0, 0.0], [0.5, 1.0], [0.62, 1.0], [0.72, -1.0], [0.9, -1.0], [1.0, 0.0]], u)
			p.chest = Vector3(-0.45 + 0.75 * k if k > 0 else -0.45 + 0.75 * k, 0, 0)
			p.head = Vector3(0.3, 0, 0)
			p.hands = [Vector3(0.1, -0.1 + 0.55 * k, -0.35 + 0.2 * maxf(k, 0)), Vector3(-0.1, -0.1 + 0.55 * k, -0.35 + 0.2 * maxf(k, 0))]
			p.feet = [Vector3(-0.25, 0.09, 0.1), Vector3(0.25, 0.09, -0.15)]
			p.hips += Vector3(0, -0.1 + 0.05 * k - (0.2 if k < -0.5 else 0.0), 0)
		&"watch", &"watch_walk":                       # the flashlight hand goes slowly from side to side
			if name == &"watch_walk":
				_gait(p, u, 0.95, 0.62, 0.07, 0.09)
				p.hips += Vector3(0.02 * w, -0.01, 0)
			else:
				p.hips.y = 0.94
			var sweep := w * (0.55 if name == &"watch" else 0.12)
			p.chest = Vector3(-0.04, sweep * 0.5, 0)
			p.head = Vector3(0.0, sweep * 0.6, 0.0)
			p.hands = [Vector3(-0.05, -0.5, 0.06), Vector3(-0.04 - sweep * 0.25, -0.12, -0.42)]
			p.wrists = [0.2, -PI / 2 + 0.3]
	return p


## On its back or on its face, `much` of the way there.
static func _lying(p: Dictionary, back: bool, much := 1.0) -> void:
	p.chest = Vector3(-0.05 if back else 0.05, 0, 0)
	p.head = Vector3(0.0, 0.5 * much, 0.15)
	p.hips = Vector3(0, 0.92, 0)
	p.feet = [Vector3(-0.2, 0.1, 0.0), Vector3(0.16, 0.16 * much + 0.09, -0.1 * much if back else 0.08 * much)]
	p.toes = [-0.6 * much, -0.5 * much]
	p.hands = [Vector3(-0.42, -0.2, 0.0), Vector3(0.36, 0.15, 0.0)]
	p.turn = Vector3(PI / 2 if back else -PI / 2, 0, 0) * much
	p.shift = Vector3(0, 0.13 * much, 0)
