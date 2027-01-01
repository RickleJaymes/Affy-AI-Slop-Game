## What the special ones wear and carry, where they can be hit for it, and the lights that give them away.
class_name Gear

const AMBER := Color(1.0, 0.62, 0.15)
static var _cache := {}
static var _xray := {}


static func body_of(kind: int, look: int) -> Mesh:
	if kind == Zed.COMMON:
		return People.dead(&"dummy" if look % 4 else &"dont_know", look)
	var key := "special%d_%d" % [kind, look % 5 if kind == Zed.PRETENDER else 0]
	if not _cache.has(key):
		_cache[key] = People.build(_clothes(kind, look), 400 + kind)
	return _cache[key]


static func _clothes(kind: int, look: int) -> Dictionary:
	var pale := Color(0.47, 0.52, 0.42)
	match kind:
		Zed.TOW:
			return {"skin": pale, "top": Color(0.24, 0.27, 0.33), "inner": Color(0.5, 0.46, 0.38), "open": true, "legs": Color(0.24, 0.27, 0.33), "style": "cap", "hat": Color(0.86, 0.5, 0.12), "hair": Color(0.3, 0.25, 0.2), "belt": AMBER.darkened(0.2), "straps": AMBER,
				"eyes": AMBER, "blood": 0.5, "wide": 1.12, "gloves": Color(0.2, 0.17, 0.14), "shoes": Color(0.16, 0.13, 0.1), "beard": 0.5}
		Zed.FRY:
			return {"skin": Color(0.62, 0.42, 0.35), "top": Color(0.82, 0.8, 0.74), "short": true, "legs": Color(0.17, 0.17, 0.2), "waist": Color(0.78, 0.7, 0.52), "style": "bald", "hair": Color(0.2, 0.15, 0.12), "eyes": Color(1.0, 0.72, 0.3), "blood": 0.45, "wide": 1.42, "belly": 0.15,
				"gloves": Color(0.75, 0.2, 0.12), "shoes": Color(0.1, 0.1, 0.1), "stains": true}
		Zed.CART:
			return {"skin": Color(0.5, 0.5, 0.45), "top": Color(0.85, 0.82, 0.74), "legs": Color(0.24, 0.24, 0.3), "vest": Color(0.1, 0.5, 0.3), "style": "tail", "female": true, "hair": Color(0.72, 0.64, 0.42), "eyes": Color(0.6, 1.0, 0.6), "blood": 0.7, "wide": 0.9, "shoes": Color(0.9, 0.9, 0.88)}
		Zed.DEACON:
			return {"skin": Color(0.6, 0.6, 0.54), "top": Color(0.085, 0.08, 0.1), "collar": Color(0.92, 0.91, 0.87), "legs": Color(0.08, 0.075, 0.09), "jacket": true, "cuffs": Color(0.9, 0.89, 0.85), "style": "old", "hair": Color(0.82, 0.8, 0.75), "eyes": Color(1.0, 0.9, 0.5), "blood": 0.25, "wide": 0.92,
				"scarf": Color(0.5, 0.1, 0.16), "shoes": Color(0.05, 0.05, 0.05)}
		Zed.PLATES:
			return {"skin": pale, "top": Color(0.95, 0.45, 0.1), "legs": Color(0.25, 0.25, 0.26), "stripe": Color(0.95, 0.92, 0.5), "style": "helmet", "hat": Color(0.95, 0.78, 0.12), "hair": Color(0.2, 0.15, 0.1), "eyes": Color(1.0, 0.45, 0.15), "blood": 0.4, "wide": 1.42, "belly": 0.06,
				"gloves": Color(0.3, 0.24, 0.17), "shoes": Color(0.2, 0.15, 0.1)}
		Zed.PRETENDER:
			var o: Dictionary = [{"top": Color(0.42, 0.3, 0.24), "inner": Color(0.78, 0.74, 0.65), "open": true, "legs": Color(0.2, 0.26, 0.36), "style": "short"}, {"top": Color(0.24, 0.34, 0.3), "legs": Color(0.27, 0.24, 0.22), "style": "cap", "hat": Color(0.3, 0.22, 0.16)},
				{"top": Color(0.5, 0.2, 0.22), "legs": Color(0.17, 0.18, 0.24), "style": "tail", "female": true}, {"top": Color(0.5, 0.45, 0.33), "legs": Color(0.25, 0.27, 0.22), "style": "bald", "beard": 0.6}, {"top": Color(0.2, 0.22, 0.3), "hood": Color(0.24, 0.26, 0.35), "legs": Color(0.3, 0.26, 0.2), "style": "short"}][look % 5]
			o = o.duplicate()
			o.merge({"skin": Color(0.72, 0.58, 0.48), "hair": Color(0.22, 0.15, 0.1), "eyes": Color(0.92, 0.95, 1.0), "blood": 0.16, "pack": Color(0.34, 0.32, 0.24), "gloves": Color(0.2, 0.18, 0.16), "shoes": Color(0.2, 0.15, 0.11)})
			return o
		Zed.CARL:
			return {"skin": Color(0.58, 0.47, 0.44), "top": Color(0.5, 0.42, 0.36), "short": true, "inner": Color(0.58, 0.47, 0.44), "open": true, "legs": Color(0.22, 0.24, 0.3), "style": "bald", "hair": Color(0.2, 0.15, 0.12), "eyes": Color(1.0, 0.3, 0.12), "blood": 0.85, "wide": 1.7, "belly": 0.1,
				"shoes": Color(0.14, 0.11, 0.09), "belt": Color(0.2, 0.13, 0.08), "beard": 0.7}
		Zed.WATCHMAN:
			return {"skin": Color(0.56, 0.6, 0.6), "top": Color(0.13, 0.16, 0.24), "legs": Color(0.1, 0.11, 0.16), "collar": Color(0.1, 0.12, 0.19), "style": "police", "hat": Color(0.09, 0.11, 0.18), "hair": Color(0.5, 0.5, 0.5), "mustache": true, "eyes": Color(0.95, 1.0, 0.8), "blood": 0.1, "wide": 0.92, "star": true,
				"belt": Color(0.05, 0.05, 0.05), "shoes": Color(0.04, 0.04, 0.04)}
	return {}


static func mesh(name: String) -> ArrayMesh:
	if _cache.has(name):
		return _cache[name]
	var s := Shape.new(hash(name))
	match name:
		"hook":
			var c := Color(0.55, 0.55, 0.57)
			s.rod(Vector3(0, 0.12, 0), Vector3(0, 0.02, 0), 0.03, c, 6)
			for i in 6:
				var a := PI * 1.25 * i / 6.0
				var b := PI * 1.25 * (i + 1) / 6.0
				s.rod(Vector3(0, -0.07 + cos(a) * 0.09, sin(a) * 0.09), Vector3(0, -0.07 + cos(b) * 0.09, sin(b) * 0.09), 0.026 - i * 0.002, c, 5)
			s.box(Vector3(0, 0.13, 0), Vector3(0.08, 0.06, 0.08), AMBER)
		"winch":                                                            # on his back: a drum, a motor and a warning light
			s.box(Vector3(0, 0, 0.06), Vector3(0.42, 0.5, 0.06), Color(0.3, 0.3, 0.32))
			s.disc(Vector3(0, -0.04, 0.2), 0.15, 0.3, Color(0.42, 0.4, 0.36), 9)
			s.disc(Vector3(0.17, -0.04, 0.2), 0.2, 0.03, AMBER, 9)
			s.disc(Vector3(-0.17, -0.04, 0.2), 0.2, 0.03, AMBER, 9)
			s.box(Vector3(0, 0.24, 0.16), Vector3(0.34, 0.12, 0.2), AMBER.darkened(0.1))
			for i in 4:
				s.box(Vector3(-0.13 + i * 0.085, 0.24, 0.263), Vector3(0.035, 0.12, 0.01), Color(0.1, 0.1, 0.1), Vector2.ONE, Vector3(0, 0, 0.5))
			s.box(Vector3(0, 0.32, 0.16), Vector3(0.14, 0.03, 0.14), Color(0.15, 0.15, 0.15))
		"beacon":
			s.glow = 1.6
			s.loft([[Vector3.ZERO, 0.055, 0.055, AMBER], [Vector3(0, 0.1, 0), 0.045, 0.045, AMBER]], 7)
		"vat":
			var c := Color(0.6, 0.6, 0.6)
			s.loft([[Vector3(0, -0.26, 0), 0.2, 0.2, c.darkened(0.3)], [Vector3(0, -0.2, 0), 0.27, 0.27, c], [Vector3(0, 0.16, 0), 0.29, 0.29, c.lightened(0.1)], [Vector3(0, 0.2, 0), 0.31, 0.31, c]], 9, true, false)
			s.glow = 0.5
			s.loft([[Vector3(0, 0.13, 0), 0.26, 0.26, Color(0.95, 0.65, 0.12)], [Vector3(0, 0.16, 0), 0.25, 0.25, Color(1.0, 0.75, 0.2)]], 9)
			s.glow = 0.0
			for x: float in [-1.0, 1.0]:
				s.rod(Vector3(0.28 * x, 0.06, -0.09), Vector3(0.36 * x, 0.06, -0.09), 0.018, c.darkened(0.3))
				s.rod(Vector3(0.28 * x, 0.06, 0.09), Vector3(0.36 * x, 0.06, 0.09), 0.018, c.darkened(0.3))
				s.rod(Vector3(0.36 * x, 0.06, -0.09), Vector3(0.36 * x, 0.06, 0.09), 0.02, c.darkened(0.3))
		"paper_hat":
			s.extrude([[-0.15, 0.0], [0.15, 0.0], [0.13, 0.12], [0.0, 0.16], [-0.13, 0.12]], 0.16, Color(0.93, 0.92, 0.86), 0.0, 0.055, 0.05)
			s.box(Vector3(0, 0.03, 0), Vector3(0.175, 0.035, 0.305), Color(0.8, 0.12, 0.1))
		"trolley":                                                          # a shopping cart with things welded to the front of it
			var c := Color(0.66, 0.68, 0.7)
			for y in 4:
				var z := 0.3 + y * 0.012
				for x: float in [-1.0, 1.0]:
					s.rod(Vector3(0.24 * x, 0.5 + y * 0.13, z), Vector3(0.22 * x, 0.54 + y * 0.115, -0.5), 0.009, c, 4)
				s.rod(Vector3(-0.24, 0.5 + y * 0.13, z), Vector3(0.24, 0.5 + y * 0.13, z), 0.009, c, 4)
				s.rod(Vector3(-0.22, 0.54 + y * 0.115, -0.5), Vector3(0.22, 0.54 + y * 0.115, -0.5), 0.009, c, 4)
			for i in 6:
				var x := -0.22 + i * 0.088
				s.rod(Vector3(x, 0.52, 0.3), Vector3(x, 0.55, -0.5), 0.007, c, 4)
				s.rod(Vector3(x, 0.52, -0.5), Vector3(x, 0.9, -0.52), 0.007, c, 4)
				for side: float in [-1.0, 1.0]:
					s.rod(Vector3(0.24 * side, 0.52, 0.28 - i * 0.15), Vector3(0.24 * side, 0.88, 0.28 - i * 0.15), 0.007, c, 4)
			s.rod(Vector3(-0.26, 0.98, 0.42), Vector3(0.26, 0.98, 0.42), 0.022, Color(0.1, 0.55, 0.3), 6)
			for x: float in [-1.0, 1.0]:
				s.rod(Vector3(0.24 * x, 0.88, 0.3), Vector3(0.25 * x, 0.98, 0.42), 0.012, c, 4)
				s.rod(Vector3(0.22 * x, 0.5, 0.3), Vector3(0.22 * x, 0.14, 0.34), 0.014, c, 4)
				s.rod(Vector3(0.2 * x, 0.16, 0.34), Vector3(0.18 * x, 0.16, -0.5), 0.014, c, 4)
				for z: float in [0.34, -0.46]:
					s.disc(Vector3(0.2 * x, 0.065, z), 0.065, 0.035, Color(0.12, 0.12, 0.12), 8)
			for i in 5:                                                         # rebar
				var x := -0.24 + i * 0.12
				s.rod(Vector3(x * 0.8, 0.6 + 0.07 * (i % 3), -0.44), Vector3(x * 1.35, 0.68 + 0.13 * (i % 2), -1.02), 0.016, Color(0.45, 0.26, 0.18), 5)
			s.rock(Vector3(0.06, 0.7, 0.05), Vector3(0.3, 0.28, 0.34), Color(0.5, 0.3, 0.2))
			s.box(Vector3(-0.1, 0.72, -0.25), Vector3(0.2, 0.3, 0.2), Color(0.85, 0.7, 0.2), Vector2.ONE, Vector3(0.1, 0.4, 0.2))
			s.box(Vector3(0, 0.83, 0.33), Vector3(0.34, 0.1, 0.012), Color(0.92, 0.9, 0.3))
		"handbell":
			var c := Color(0.84, 0.62, 0.22)
			s.glow = 0.12
			s.loft([[Vector3(0, -0.34, 0), 0.25, 0.25, c.darkened(0.15)], [Vector3(0, -0.3, 0), 0.24, 0.24, c], [Vector3(0, -0.12, 0), 0.16, 0.16, c.lightened(0.08)], [Vector3(0, 0.0, 0), 0.12, 0.12, c], [Vector3(0, 0.05, 0), 0.05, 0.05, c.darkened(0.1)]], 10)
			s.glow = 0.0
			s.rod(Vector3(0, 0.04, 0), Vector3(0, 0.16, 0), 0.028, Color(0.3, 0.18, 0.1), 6)
			s.rock(Vector3(0, -0.37, 0), Vector3(0.09, 0.09, 0.09), Color(0.25, 0.22, 0.2))
		"frontplate":
			var c := Color(0.42, 0.42, 0.44)
			s.box(Vector3(0, 0, 0), Vector3(0.92, 1.18, 0.05), c)
			for x: float in [-1.0, 1.0]:
				for y: float in [-1.0, 1.0]:
					s.disc(Vector3(0.38 * x, 0.5 * y, -0.03), 0.03, 0.03, c.darkened(0.3), 6)
			for i in 7:
				s.box(Vector3(-0.38 + i * 0.125, -0.42, -0.028), Vector3(0.055, 0.2, 0.008), AMBER if i % 2 == 0 else Color(0.1, 0.1, 0.1), Vector2.ONE, Vector3(0, 0, 0.45))
			s.box(Vector3(0.1, 0.2, -0.028), Vector3(0.3, 0.06, 0.004), Color(0.5, 0.28, 0.16))
			s.box(Vector3(-0.2, -0.05, -0.028), Vector3(0.16, 0.2, 0.004), Color(0.48, 0.27, 0.16))
		"legplate":
			s.box(Vector3.ZERO, Vector3(0.24, 0.5, 0.04), Color(0.4, 0.4, 0.42))
			s.box(Vector3(0, 0.05, -0.022), Vector3(0.13, 0.12, 0.005), Color(0.5, 0.28, 0.16))
		"gastank":
			var c := Color(0.8, 0.16, 0.1)
			for x: float in [-1.0, 1.0]:
				s.loft([[Vector3(0.11 * x, -0.34, 0.16), 0.06, 0.06, c.darkened(0.2)], [Vector3(0.11 * x, -0.28, 0.16), 0.11, 0.11, c], [Vector3(0.11 * x, 0.2, 0.16), 0.11, 0.11, c.lightened(0.05)], [Vector3(0.11 * x, 0.28, 0.16), 0.05, 0.05, c], [Vector3(0.11 * x, 0.34, 0.16), 0.03, 0.03, Color(0.7, 0.6, 0.3)]], 8)
			s.box(Vector3(0, 0.0, 0.05), Vector3(0.4, 0.5, 0.05), Color(0.3, 0.3, 0.32))
			s.box(Vector3(0, 0.02, 0.28), Vector3(0.16, 0.16, 0.006), Color(0.95, 0.85, 0.2), Vector2.ONE, Vector3(0, 0, PI / 4))
			s.rod(Vector3(0.11, 0.34, 0.16), Vector3(-0.11, 0.34, 0.16), 0.02, Color(0.12, 0.12, 0.12))
		"sore":                                                             # what Carl doesn't want anybody to see
			s.glow = 0.55
			var c := Color(0.95, 0.24, 0.12)
			s.rock(Vector3(0, 0, 0.05), Vector3(0.34, 0.42, 0.14), c)
			s.glow = 0.9
			for i in 7:
				s.rock(Vector3(cos(i * 0.9) * 0.1, sin(i * 0.9) * 0.14, 0.12), Vector3(0.09, 0.09, 0.07), Color(1.0, 0.6, 0.2))
			s.glow = 0.0
			for i in 9:
				var a := TAU * i / 9.0
				s.box(Vector3(cos(a) * 0.19, sin(a) * 0.24, 0.05), Vector3(0.09, 0.12, 0.05), Color(0.45, 0.2, 0.18), Vector2(0.5, 1), Vector3(0, 0, a - PI / 2))
		"bigfist":
			s.rock(Vector3(0, -0.07, 0), Vector3(0.24, 0.26, 0.24), Color(0.6, 0.45, 0.42))
			for i in 3:
				s.rock(Vector3(-0.06 + i * 0.06, -0.17, -0.06), Vector3(0.09, 0.1, 0.1), Color(0.52, 0.34, 0.32))
			s.loft([[Vector3(0, 0.04, 0), 0.08, 0.08, Color(0.35, 0.33, 0.3)], [Vector3(0, 0.1, 0), 0.085, 0.085, Color(0.35, 0.33, 0.3)]], 7)
		"flashlight":
			s.rod(Vector3(0, 0.02, 0.1), Vector3(0, 0.02, -0.12), 0.028, Color(0.12, 0.12, 0.13), 7)
			s.rod(Vector3(0, 0.02, -0.12), Vector3(0, 0.02, -0.19), 0.045, Color(0.16, 0.16, 0.17), 8)
			s.glow = 2.5
			s.rod(Vector3(0, 0.02, -0.19), Vector3(0, 0.02, -0.195), 0.04, Color(1.0, 0.98, 0.85), 8)
		"keys":
			for i in 5:
				s.box(Vector3(0.02 * (i - 2), -0.06, 0.012 * (i % 2)), Vector3(0.014, 0.09, 0.005), [Color(0.8, 0.7, 0.3), Color(0.7, 0.7, 0.72)][i % 2], Vector2.ONE, Vector3(0, 0, 0.18 * (i - 2)))
	_cache[name] = s.commit()
	return _cache[name]


static func _hang(z: Zed, into: Node3D, name: String, bone: int, xf := Transform3D.IDENTITY) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = name
	m.mesh = mesh(name)
	m.set_meta("bone", bone)
	m.set_meta("xf", xf)
	into.add_child(m)
	m.transform = (z.sk.get_bone_global_pose(bone) if bone >= 0 else Transform3D.IDENTITY) * xf
	return m


static func of(z: Zed) -> Node3D:
	if z.kind in [Zed.COMMON, Zed.PRETENDER]:
		return null
	var n := Node3D.new()
	var light: Light3D
	match z.kind:
		Zed.TOW:
			_hang(z, n, "winch", People.CHEST, Transform3D(Basis.IDENTITY, Vector3(0, 0.16, 0.08)))
			var b := _hang(z, n, "beacon", People.CHEST, Transform3D(Basis.IDENTITY, Vector3(0, 0.49, 0.24)))
			_hang(z, n, "hook", People.HAND_R, Transform3D(Basis.IDENTITY, Vector3(0, -0.18, 0)))
			light = Build.lamp_light(b, Vector3(0, 0.15, 0.1), AMBER, 1.5, 7.0)
			var wire := MeshInstance3D.new()
			wire.name = "cable"
			wire.visible = false
			var s := Shape.new()
			s.loft([[Vector3.ZERO, 0.018, 0.018, Color(0.3, 0.3, 0.3)], [Vector3(0, 1, 0), 0.018, 0.018, Color(0.3, 0.3, 0.3)]], 5)
			wire.mesh = s.commit()
			wire.top_level = true
			n.add_child(wire)
		Zed.FRY:
			_hang(z, n, "vat", -1)
			_hang(z, n, "paper_hat", People.HEAD, Transform3D(Basis.IDENTITY, Vector3(0, 0.225, 0.0)))
		Zed.CART:
			_hang(z, n, "trolley", -1, Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.92)))
		Zed.DEACON:
			_hang(z, n, "handbell", -1)
		Zed.PLATES:
			_hang(z, n, "frontplate", -1, Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0, 1.02, -0.46)))
			_hang(z, n, "gastank", People.CHEST, Transform3D(Basis.IDENTITY, Vector3(0, 0.16, 0.13)))
			for i in 2:
				_hang(z, n, "legplate", People.THIGH_L + i * 3, Transform3D(Basis.IDENTITY, Vector3(0, -0.2, -0.12)))
				_hang(z, n, "legplate", People.SHIN_L + i * 3, Transform3D(Basis.IDENTITY, Vector3(0, -0.2, -0.1)).scaled_local(Vector3(0.9, 0.8, 1)))
		Zed.CARL:
			_hang(z, n, "sore", People.CHEST, Transform3D(Basis.IDENTITY, Vector3(0, 0.17, 0.2)))
			for i in 2:
				_hang(z, n, "bigfist", People.HAND_L + i * 3, Transform3D(Basis.IDENTITY, Vector3.ZERO))
		Zed.WATCHMAN:
			var f := _hang(z, n, "flashlight", People.HAND_R, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, -0.07, 0)))
			_hang(z, n, "keys", People.HIPS, Transform3D(Basis.IDENTITY, Vector3(0.17, 0.0, 0)))
			var s := SpotLight3D.new()
			s.name = "beam"
			s.light_color = Color(1.0, 0.95, 0.78)
			s.light_energy = 5.0
			s.spot_range = 15.0
			s.spot_angle = 17.0
			s.shadow_enabled = true
			s.position = Vector3(0, 0.02, -0.2)
			f.add_child(s)
	if light:
		light.name = "light"
	return n


## Where things are this frame: on their bones, or between the hands.
static func frame(z: Zed, _dt: float) -> void:
	for m: Node in z.gear.get_children():
		if m.has_meta("loose"):
			continue
		if m.has_meta("bone") and m.get_meta("bone") >= 0:
			(m as Node3D).transform = z.sk.get_bone_global_pose(m.get_meta("bone")) * m.get_meta("xf")
	var l := z.sk.get_bone_global_pose(People.HAND_L) * Vector3(0, -0.08, 0)
	var r := z.sk.get_bone_global_pose(People.HAND_R) * Vector3(0, -0.08, 0)
	match z.kind:
		Zed.FRY:
			var v: Node3D = z.gear.get_node("vat")
			if not v.has_meta("loose"):
				var up := clampf((l.y - 1.3) * 3.0, 0.0, 1.0)
				v.position = (l + r) * 0.5 + Vector3(0, lerpf(0.0, 0.24, up), 0)
				v.rotation = Vector3(-1.9 if z.clip == &"heave" and z.anim.current_animation_position > 1.2 else 0.0, 0, 0)
		Zed.DEACON:
			var b: Node3D = z.gear.get_node("handbell")
			b.position = (l + r) * 0.5 + Vector3(0, -0.06, -0.03)
			b.rotation = Vector3(sin(z.anim.current_animation_position / 1.35 * TAU) * 0.9 if z.clip == &"ring" else 0.0, 0, 0)
		Zed.TOW:
			var on := fposmod(Time.get_ticks_msec() * 0.0016, 1.0) < 0.55 or z.phase > 0
			z.gear.get_node("beacon").visible = on
			var h: Node3D = z.gear.get_node("hook")
			if z.phase == 1:                                                # round and round over his head
				var a := z.anim.current_animation_position / 1.1 * TAU * 3.0
				h.position = r + Vector3(cos(a) * 0.5, 0.25, sin(a) * 0.5)
			h.visible = z.phase < 2
		Zed.CART:
			var c: Node3D = z.gear.get_node("trolley")
			if not c.has_meta("loose"):
				var k := 1.0 if z.clip == &"cart_rear" else 0.0
				c.rotation.x = lerpf(c.rotation.x, k * 0.16 * absf(sin(Time.get_ticks_msec() * 0.016)), 0.5)


static func xray(color: Color) -> ShaderMaterial:
	if not _xray.has(color):
		var m := ShaderMaterial.new()
		m.shader = load("res://src/art/xray.gdshader")
		m.set_shader_parameter("color", color)
		_xray[color] = m
	return _xray[color]


## Specials have more places to hit than heads and arms. Returns the nearer of `best` and what is found.
static func probe(z: Zed, from: Vector3, to: Vector3, best: Array) -> Array:
	var ball := func(name: String, at: Vector3, r: float, part: int) -> void:
		var n: Node3D = z.gear.get_node_or_null(name)
		if n == null or n.has_meta("loose") or not n.visible:
			return
		var c := n.global_transform * at
		var near := Geometry3D.get_closest_point_to_segment(c, from, to)
		var d := near.distance_to(c)
		if d < r * z.size:
			var t := from.distance_to(near) - sqrt(maxf(r * r * z.size * z.size - d * d, 0.0))
			if t < best[0]:
				best[0] = t
				best[1] = part
	match z.kind:
		Zed.FRY:
			ball.call("vat", Vector3.ZERO, 0.3, Zed.WEAK)
		Zed.DEACON:
			ball.call("handbell", Vector3(0, -0.18, 0), 0.24, Zed.WEAK)
		Zed.CARL:
			ball.call("sore", Vector3.ZERO, 0.27, Zed.WEAK)
		Zed.PLATES:
			ball.call("gastank", Vector3(0, 0, 0.17), 0.3, Zed.WEAK)
			var p: Node3D = z.gear.get_node_or_null("frontplate")
			if p and not p.has_meta("loose"):
				var inv := p.global_transform.affine_inverse()
				var a := inv * from
				var b := inv * to
				if a.z < 0.0 and b.z > 0.0:                                        # from in front only
					var q := a.lerp(b, a.z / (a.z - b.z))
					if absf(q.x) < 0.46 and absf(q.y) < 0.6:
						var t := from.distance_to(p.global_transform * q)
						if t < best[0]:
							best[0] = t
							best[1] = Zed.ARMOR
			for i in 2:
				for bone: int in [People.THIGH_L + i * 3, People.SHIN_L + i * 3]:            # the legs are covered in front
					var c := z.joint(bone) + Vector3(0, -0.2 * z.size, 0) - z.global_basis.z * 0.12
					var near := Geometry3D.get_closest_point_to_segment(c, from, to)
					if near.distance_to(c) < 0.16 * z.size and (to - from).dot(z.global_basis.z) > 0.0 and from.distance_to(near) < best[0]:
						best[0] = from.distance_to(near) - 0.1
						best[1] = Zed.ARMOR
	return best


## It has died: what it carried goes its own way.
static func drop(z: Zed) -> void:
	var l: Node = z.gear.find_child("light", true, false)
	if l:
		l.queue_free()
	for name: String in ["vat", "handbell", "hook", "trolley", "frontplate", "flashlight"]:
		var n: Node3D = z.gear.get_node_or_null(name)
		if n == null or n.has_meta("loose"):
			continue
		n.set_meta("loose", true)
		var xf := n.global_transform
		n.top_level = true
		n.global_transform = xf
		var y := 0.0
		var hit := z.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(xf.origin + Vector3(0, 0.3, 0), xf.origin - Vector3(0, 8, 0), Build.WALLS | Build.THINGS))
		y = hit.position.y if not hit.is_empty() else z.position.y
		var t := n.create_tween().set_parallel()
		var rest: float = {"vat": 0.25, "handbell": 0.24, "hook": 0.08, "trolley": 0.25, "frontplate": 0.04, "flashlight": 0.05}[name] * z.size
		t.tween_property(n, "global_position:y", y + rest, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)
		var tip: Vector3 = {"vat": Vector3(0, xf.basis.get_euler().y, 1.5), "handbell": Vector3(1.4, 0.4, 0), "hook": Vector3(0, 0, 1.4), "trolley": Vector3(0, xf.basis.get_euler().y + 0.5, 1.5), "frontplate": Vector3(-PI / 2, xf.basis.get_euler().y, 0), "flashlight": Vector3(0, 0.8, 0)}[name]
		t.tween_property(n, "global_rotation", tip, 0.45)
		if name in ["trolley", "frontplate", "vat"]:
			Sound.at("impact_world", xf.origin, 0.0, 9.0, 0.55)
		if name == "handbell":
			Sound.at("bell", xf.origin, -6.0, 10.0, 0.8)


static func flames(size := 1.0, amount := 14) -> Node3D:
	var p := CPUParticles3D.new()
	p.mesh = _flame()
	p.amount = amount
	p.lifetime = 0.55
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.34 * size
	p.direction = Vector3.UP
	p.spread = 14.0
	p.gravity = Vector3(0, 3.5, 0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.6
	p.scale_amount_min = 0.14 * size
	p.scale_amount_max = 0.34 * size
	p.angular_velocity_max = 200.0
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.35))
	g.set_color(1, Color(0.35, 0.06, 0.03))
	g.add_point(0.45, Color(1.0, 0.45, 0.1))
	p.color_ramp = g
	var c := Curve.new()
	c.add_point(Vector2(0, 0.5))
	c.add_point(Vector2(0.25, 1))
	c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	return p


static func _flame() -> ArrayMesh:
	if not _cache.has("flame"):
		var s := Shape.new()
		s.rock(Vector3.ZERO, Vector3.ONE, Color.WHITE)
		var m := s.commit()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		m.surface_set_material(0, mat)
		_cache["flame"] = m
	return _cache["flame"]
