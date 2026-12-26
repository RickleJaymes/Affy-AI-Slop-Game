## 3D look of every item: lying in the world as a pickup, and photographed for the inventory
## pictures (tools/make_icons.gd). The shape is picked by ItemData.icon.
class_name ItemModel

const STEEL := Color(0.62, 0.63, 0.65)
const BRASS := Color(0.86, 0.66, 0.32)
const PAPER := Color(0.9, 0.87, 0.78)

static var _cache := {}


## Mesh with its origin on the ground, or null for weapons (they have their own scenes).
static func mesh(item: ItemData) -> ArrayMesh:
	if item.is_weapon():
		return null
	if item.icon == ItemData.Icon.PARTS:
		return _sculpted(item)
	if not _cache.has(item.id):
		var kit := MeshKit.new()
		_shape(kit, item)
		_cache[item.id] = kit.commit()
	return _cache[item.id]


static func _sculpted(item: ItemData) -> ArrayMesh:
	if not _cache.has(item.id):
		var m := (load("res://assets/models/%s.res" % item.id) as ArrayMesh).duplicate() as ArrayMesh
		m.surface_set_material(0, preload("res://assets/materials/gun.tres"))
		_cache[item.id] = m
	return _cache[item.id]


static func _shape(k: MeshKit, item: ItemData) -> void:
	var c := item.color
	match item.icon:
		ItemData.Icon.BULLETS:
			if item.id == &"shells":
				_shells(k, c)
			else:
				_ammo(k, c, {&"rifle_ammo": 1.55, &"heavy_ammo": 2.0}.get(item.id, 0.8))
		ItemData.Icon.BOLTS:
			for i in 6:
				var at := Vector3((i % 3 - 1) * 0.018, 0.012 + (i / 3) * 0.017, 0)
				k.rod(at + Vector3(0, 0, 0.16), at - Vector3(0, 0, 0.16), 0.0055, Color(0.12, 0.12, 0.13), 0.2, 0.5, 8)
				k.lathe([Vector2(0.008, 0), Vector2(0.007, 0.02), Vector2(0, 0.045)], MeshKit.place(at - Vector3(0, 0, 0.16), Vector3(-PI * 0.5, 0, 0)), STEEL, 0.9, 0.3, 8)
				k.block(Vector3(0.022, 0.0015, 0.05), MeshKit.place(at + Vector3(0, 0, 0.13)), Color(0.75, 0.3, 0.08), 0.0, 0.7, 0.0005)
			for z: float in [-0.05, 0.06]:
				k.block(Vector3(0.066, 0.044, 0.014), MeshKit.place(Vector3(0, 0.022, z)), Color(0.24, 0.16, 0.1), 0.0, 0.9, 0.003)
		ItemData.Icon.MOLOTOV:
			var glass := Color(0.2, 0.11, 0.035)
			var beer := Color(0.75, 0.62, 0.35)
			k.lathe([Vector2(0, 0), Vector2(0.033, 0), Vector2(0.036, 0.01), Vector2(0.036, 0.04), Vector2(0.0365, 0.041), Vector2(0.0365, 0.1), Vector2(0.036, 0.101), Vector2(0.035, 0.13), Vector2(0.015, 0.175), Vector2(0.0135, 0.225), Vector2(0.016, 0.227), Vector2(0.015, 0.24)],
					Transform3D.IDENTITY, glass, 0.0, 0.12, 20, [glass, glass, glass, beer, beer, beer, glass, glass, glass, glass, glass, glass])
			for i in 3:
				k.block(Vector3(0.022, 0.05, 0.007), MeshKit.place(Vector3((i - 1) * 0.012, 0.25 - i * 0.008, 0.004 * i), Vector3(0.2, i * 1.1, (i - 1) * 0.7)), Color(0.72, 0.66, 0.54), 0.0, 0.95, 0.003)
		ItemData.Icon.PIPE_BOMB:
			var lying := MeshKit.place(Vector3(-0.11, 0.034, 0), Vector3(0, 0, -PI * 0.5))
			k.lathe([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.032, 0.03), Vector2(0.025, 0.031), Vector2(0.025, 0.189), Vector2(0.032, 0.19), Vector2(0.032, 0.22), Vector2(0, 0.22)], lying, c, 0.9, 0.42, 16)
			k.block(Vector3(0.075, 0.03, 0.045), MeshKit.place(Vector3(0, 0.07, 0)), Color(0.07, 0.07, 0.07), 0.0, 0.6, 0.005)
			k.block(Vector3(0.05, 0.004, 0.026), MeshKit.place(Vector3(0, 0.086, 0)), Color(0.9, 0.12, 0.06), 0.0, 0.3, 0.001)
			for x: float in [-0.055, 0.055]:
				k.lathe([Vector2(0.026, 0), Vector2(0.0285, 0), Vector2(0.0285, 0.018), Vector2(0.026, 0.018)], MeshKit.place(Vector3(x - 0.009, 0.034, 0), Vector3(0, 0, -PI * 0.5)), Color(0.55, 0.5, 0.42), 0.0, 0.8, 16)
			k.rod(Vector3(0.03, 0.07, 0.02), Vector3(0.095, 0.045, 0.028), 0.0035, Color(0.7, 0.1, 0.06), 0.0, 0.6, 6)
			k.rod(Vector3(0.03, 0.075, -0.015), Vector3(0.098, 0.05, -0.022), 0.0035, Color(0.1, 0.25, 0.6), 0.0, 0.6, 6)
		ItemData.Icon.KEY:
			k.block(Vector3(0.24, 0.12, 0.17), MeshKit.place(Vector3(0, 0.06, 0)), c, 0.3, 0.5, 0.012)
			k.block(Vector3(0.1, 0.03, 0.02), MeshKit.place(Vector3(0, 0.135, 0)), Color(0.1, 0.1, 0.1), 0.3, 0.5, 0.004)
			k.block(Vector3(0.07, 0.05, 0.004), MeshKit.place(Vector3(-0.04, 0.07, 0.086)), Color(0.35, 0.8, 0.4), 0.0, 0.3, 0.001)
			for i in 3:
				k.rod(Vector3(0.03 + i * 0.028, 0.07, 0.084), Vector3(0.03 + i * 0.028, 0.07, 0.096), 0.009, STEEL, 0.9, 0.3, 10)
		ItemData.Icon.BANDAGE:
			var lying := MeshKit.place(Vector3(-0.05, 0.05, 0), Vector3(0, 0, -PI * 0.5))
			k.lathe([Vector2(0.012, 0), Vector2(0.05, 0), Vector2(0.05, 0.1), Vector2(0.012, 0.1), Vector2(0.012, 0)], lying, c, 0.0, 0.95, 20)
			for i in 3:
				k.lathe([Vector2(0.022 + i * 0.01, 0.1005), Vector2(0.025 + i * 0.01, 0.1005)], lying, c.darkened(0.45), 0.0, 0.95, 20)
			k.block(Vector3(0.1, 0.004, 0.13), MeshKit.place(Vector3(0, 0.004, 0.06)), c, 0.0, 0.95, 0.001)
			k.block(Vector3(0.05, 0.006, 0.03), MeshKit.place(Vector3(0, 0.099, 0.012), Vector3(0.24, 0, 0)), Color(0.8, 0.3, 0.25), 0.0, 0.8, 0.001)
		ItemData.Icon.MEDKIT:
			k.block(Vector3(0.34, 0.1, 0.24), MeshKit.place(Vector3(0, 0.055, 0)), c, 0.0, 0.5, 0.02)
			k.block(Vector3(0.34, 0.07, 0.24), MeshKit.place(Vector3(0, 0.145, 0)), c, 0.0, 0.5, 0.02)
			k.block(Vector3(0.35, 0.012, 0.25), MeshKit.place(Vector3(0, 0.107, 0)), c.darkened(0.5), 0.0, 0.5, 0.003)
			k.block(Vector3(0.035, 0.006, 0.12), MeshKit.place(Vector3(0, 0.181, 0)), Color(0.96, 0.95, 0.9), 0.0, 0.6, 0.001)
			k.block(Vector3(0.12, 0.006, 0.035), MeshKit.place(Vector3(0, 0.1812, 0)), Color(0.96, 0.95, 0.9), 0.0, 0.6, 0.001)
			for x: float in [-0.09, 0.09]:
				k.block(Vector3(0.035, 0.05, 0.012), MeshKit.place(Vector3(x, 0.11, 0.124)), STEEL, 0.9, 0.35, 0.003)
			k.rod(Vector3(-0.05, 0.12, 0.135), Vector3(0.05, 0.12, 0.135), 0.008, Color(0.12, 0.12, 0.12))
		ItemData.Icon.CAN:
			var soda := item.category == ItemData.Category.DRINK
			var r := 0.034 if soda else 0.045
			var h := 0.125 if soda else 0.12
			var tin := STEEL.lightened(0.2)
			var top := c if soda else tin
			k.lathe([Vector2(0, 0), Vector2(r * 0.9, 0), Vector2(r, h * 0.05), Vector2(r, h * 0.16), Vector2(r, h * 0.52), Vector2(r, h * 0.84), Vector2(r, h * 0.93), Vector2(r * 0.88, h), Vector2(r * 0.82, h), Vector2(r * 0.8, h * 0.97), Vector2(0, h * 0.97)],
					Transform3D.IDENTITY, c, 0.55, 0.32, 24, [tin, tin, top, c, c.lightened(0.35) if soda else PAPER, top, tin, tin, tin, tin])
			k.block(Vector3(0.018, 0.003, 0.03), MeshKit.place(Vector3(0, h + 0.001, 0.004)), tin, 0.9, 0.3, 0.001)
		ItemData.Icon.BAR:
			k.block(Vector3(0.13, 0.024, 0.045), MeshKit.place(Vector3(0, 0.014, 0)), c, 0.25, 0.35, 0.01)
			k.block(Vector3(0.075, 0.003, 0.03), MeshKit.place(Vector3(0, 0.0265, 0)), PAPER, 0.0, 0.5, 0.001)
			for x: float in [-1.0, 1.0]:
				k.block(Vector3(0.022, 0.005, 0.052), MeshKit.place(Vector3(x * 0.074, 0.015, 0), Vector3(0, 0, x * 0.1)), c.lightened(0.25), 0.45, 0.3, 0.002)
		ItemData.Icon.BOTTLE:
			var label := Color(0.9, 0.94, 0.97)
			k.lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.038, 0.012), Vector2(0.038, 0.07), Vector2(0.0385, 0.071), Vector2(0.0385, 0.135), Vector2(0.038, 0.136), Vector2(0.037, 0.165), Vector2(0.016, 0.205), Vector2(0.015, 0.214)],
					Transform3D.IDENTITY, c, 0.0, 0.12, 24, [c, c, c, label, label, label, c, c, c])
			k.lathe([Vector2(0.018, 0.212), Vector2(0.018, 0.236), Vector2(0.0, 0.237)], Transform3D.IDENTITY, Color(0.93, 0.93, 0.93), 0.0, 0.5, 20)
		ItemData.Icon.SCRAP:
			k.sheet(Vector3(0.3, 0.008, 0.2), MeshKit.place(Vector3(0, 0.03, 0), Vector3(0.12, 0.3, 0.1)), Color(0.8, 0.8, 0.82))
			k.sheet(Vector3(0.18, 0.008, 0.16), MeshKit.place(Vector3(0.05, 0.07, -0.02), Vector3(-0.25, -0.5, 0.2)), Color(0.9, 0.82, 0.75))
			k.rod(Vector3(-0.17, 0.05, 0.1), Vector3(0.14, 0.09, -0.02), 0.017, STEEL, 0.9, 0.5, 12)
			k.lathe([Vector2(0.018, 0), Vector2(0.05, 0), Vector2(0.055, 0.008), Vector2(0.055, 0.016), Vector2(0.05, 0.024), Vector2(0.018, 0.024), Vector2(0.018, 0)], MeshKit.place(Vector3(-0.07, 0.07, -0.05), Vector3(0.5, 0, 0.3)), Color(0.45, 0.42, 0.4), 0.9, 0.5, 14)
		ItemData.Icon.WOOD:
			for i in 4:
				k.board(Vector3(0.95 - i * 0.06, 0.035, 0.14), MeshKit.place(Vector3([0, 0.02, -0.03, 0.02][i], 0.02 + (i / 2) * 0.038, [-0.076, 0.076, -0.05, 0.09][i]), Vector3(0, [0.0, 0.03, 0.12, -0.08][i], 0)), Color(1.9, 1.7, 1.45))
		ItemData.Icon.GAS_CAN:
			k.block(Vector3(0.36, 0.42, 0.17), MeshKit.place(Vector3(0, 0.21, 0)), c, 0.2, 0.45, 0.03)
			for y: float in [0.13, 0.29]:
				k.block(Vector3(0.28, 0.05, 0.185), MeshKit.place(Vector3(0, y, 0)), c * 0.8, 0.2, 0.5, 0.01)
			k.rod(Vector3(-0.1, 0.42, 0), Vector3(-0.1, 0.49, 0), 0.014, c, 0.2, 0.5)
			k.rod(Vector3(0.08, 0.42, 0), Vector3(0.08, 0.49, 0), 0.014, c, 0.2, 0.5)
			k.rod(Vector3(-0.1, 0.485, 0), Vector3(0.08, 0.485, 0), 0.016, c, 0.2, 0.5)
			k.rod(Vector3(0.13, 0.4, 0), Vector3(0.2, 0.52, 0), 0.025, Color(0.7, 0.55, 0.1), 0.0, 0.6)
		ItemData.Icon.CLOTH:
			for i in 5:
				k.block(Vector3(0.24 - i * 0.02, 0.011, 0.17 - i * 0.012), MeshKit.place(Vector3((i % 2) * 0.01, 0.008 + i * 0.011, (i % 3) * 0.008), Vector3(0, (i - 2) * 0.09, (i % 2) * 0.03)), c * (0.75 + 0.07 * i), 0.0, 0.98, 0.004)
			k.block(Vector3(0.07, 0.004, 0.11), MeshKit.place(Vector3(0.13, 0.02, 0.03), Vector3(0, 0.3, -0.35)), c * 0.8, 0.0, 0.98, 0.002)
		ItemData.Icon.TAPE:
			var roll := MeshKit.place(Vector3(0, 0, 0))
			k.lathe([Vector2(0.038, 0), Vector2(0.066, 0), Vector2(0.066, 0.05), Vector2(0.038, 0.05), Vector2(0.038, 0)], roll, c, 0.35, 0.4, 28)
			k.lathe([Vector2(0.034, 0.002), Vector2(0.039, 0.002), Vector2(0.039, 0.049), Vector2(0.034, 0.049), Vector2(0.034, 0.002)], roll, Color(0.5, 0.38, 0.24), 0.0, 0.9, 24)
			k.block(Vector3(0.075, 0.049, 0.0015), MeshKit.place(Vector3(0.05, 0.025, 0.063), Vector3(0, -0.15, 0)), c * 1.1, 0.35, 0.4, 0.0005)
		ItemData.Icon.NAILS:
			for i in 15:
				var a := i * 2.4
				var from := Vector3(cos(a) * 0.012 * sqrt(i), 0.006 + 0.004 * (i % 4), sin(a) * 0.012 * sqrt(i))
				var to := from + Vector3(cos(a * 1.7), 0.03 * (i % 3), sin(a * 1.7)) * 0.075
				k.rod(from, to, 0.0026, c * (0.7 + 0.05 * (i % 6)), 0.85, 0.45, 6)
				k.rod(from, from - (to - from).normalized() * 0.003, 0.006, c, 0.85, 0.45, 8)
		ItemData.Icon.ROPE:
			for i in 5:
				var turn := MeshKit.place(Vector3(0.004 * (i % 2), 0.016 + i * 0.02, 0.004 * (i % 3)), Vector3(0.05 * (i % 2), i, 0.04 * (i % 3)))
				for j in 20:
					k.rod(turn * (Vector3(cos(j * TAU / 20), 0, sin(j * TAU / 20)) * 0.1), turn * (Vector3(cos((j + 1) * TAU / 20), 0, sin((j + 1) * TAU / 20)) * 0.1), 0.0115, c * (0.85 + 0.12 * (j % 2)), 0.0, 0.95, 7)
			k.rod(Vector3(0.11, 0.03, 0), Vector3(-0.11, 0.09, 0.01), 0.013, c * 0.75, 0.0, 0.95, 7)
		ItemData.Icon.GLASS:
			for i in 3:
				var skew := Basis(Vector3(1, 0, 0.9 - 0.7 * i), Vector3.UP, Vector3(-0.5 + 0.45 * i, 0, 1))
				k.block(Vector3(0.1 - i * 0.02, 0.005, 0.13 - i * 0.025), Transform3D(skew.rotated(Vector3.UP, i * 1.3), Vector3(0.09 * (i - 1), 0.004 + i * 0.006, 0.03 * i)), c, 0.1, 0.08, 0.001)
		ItemData.Icon.HERB:
			var red := item.category == ItemData.Category.FOOD
			for i in 9:
				var a := (i - 4) * 0.13
				var tip := Vector3(sin(a) * 0.24, 0.02 + 0.01 * (i % 3), -cos(a) * 0.24 + 0.08)
				k.rod(Vector3((i - 4) * 0.004, 0.015, 0.1), tip, 0.0032, Color(0.2, 0.26, 0.11) if not red else Color(0.2, 0.13, 0.08), 0.0, 0.9, 5)
				k.block(Vector3(0.05, 0.002, 0.016), MeshKit.place(tip * Vector3(0.7, 1, 0.7), Vector3(0.1, a * 3.0, 0.2)), Color(0.22, 0.32, 0.12), 0.0, 0.9, 0.0008)
				if red:
					k.lathe([Vector2(0, 0), Vector2(0.014, 0.008), Vector2(0.016, 0.02), Vector2(0.006, 0.033), Vector2(0, 0.034)], MeshKit.place(tip), c, 0.0, 0.35, 9)
				else:
					k.lathe([Vector2(0, 0), Vector2(0.026, 0.008), Vector2(0.03, 0.014), Vector2(0, 0.02)], MeshKit.place(tip), Color(0.85, 0.83, 0.72), 0.0, 0.95, 9)
			k.lathe([Vector2(0.017, 0), Vector2(0.02, 0.001), Vector2(0.02, 0.02), Vector2(0.017, 0.021)], MeshKit.place(Vector3(0, 0.016, 0.075), Vector3(PI * 0.5, 0, 0)), Color(0.5, 0.42, 0.28), 0.0, 0.9, 12)
		ItemData.Icon.PILLS:
			k.lathe([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.034, 0.004), Vector2(0.034, 0.02), Vector2(0.0345, 0.021), Vector2(0.0345, 0.062), Vector2(0.034, 0.063), Vector2(0.034, 0.078), Vector2(0.026, 0.085)], Transform3D.IDENTITY, c, 0.0, 0.25, 22, [c, c, c, PAPER, PAPER, PAPER, c, c])
			k.lathe([Vector2(0.03, 0.083), Vector2(0.036, 0.083), Vector2(0.036, 0.106), Vector2(0.032, 0.109), Vector2(0, 0.109)], Transform3D.IDENTITY, Color(0.93, 0.93, 0.92), 0.0, 0.5, 22)
			k.block(Vector3(0.03, 0.008, 0.0015), MeshKit.place(Vector3(0, 0.045, 0.0345)), Color(0.7, 0.12, 0.1), 0.0, 0.7, 0.0005)
			for i in 3:
				k.lathe([Vector2(0, 0), Vector2(0.007, 0.001), Vector2(0.007, 0.005), Vector2(0, 0.006)], MeshKit.place(Vector3(0.05 + 0.014 * (i % 2), 0, 0.012 * i)), Color(0.92, 0.9, 0.86), 0.0, 0.6, 10)
		ItemData.Icon.STONE:
			k.lathe([Vector2(0, 0), Vector2(0.032, 0.004), Vector2(0.046, 0.022), Vector2(0.04, 0.045), Vector2(0.018, 0.057), Vector2(0, 0.058)], Transform3D(Basis.from_scale(Vector3(1.15, 1, 0.85)), Vector3.ZERO), c, 0.0, 0.95, 8)
		_:
			_kit_bundle(k, item)


## Open cartridge box with rounds standing in it and two lying beside it.
static func _ammo(k: MeshKit, c: Color, tall: float) -> void:
	var w := 0.12
	var d := 0.075
	var h := 0.036 * tall
	k.block(Vector3(w, h, d), MeshKit.place(Vector3(0, h * 0.5, 0)), c.darkened(0.25), 0.0, 0.9, 0.003)
	k.block(Vector3(w + 0.001, h * 0.35, d + 0.001), MeshKit.place(Vector3(0, h * 0.5, 0)), PAPER, 0.0, 0.9, 0.001)
	k.block(Vector3(w, 0.003, d * 0.7), MeshKit.place(Vector3(0, h + 0.018, -d * 0.62), Vector3(-0.95, 0, 0)), c.darkened(0.1), 0.0, 0.9, 0.001)
	for x in 5:
		for z in 3:
			_round(k, MeshKit.place(Vector3((x - 2) * 0.021, h * 0.45, (z - 1) * 0.021)), tall)
	_round(k, MeshKit.place(Vector3(-0.03, 0.008, 0.062), Vector3(0, 0.3, -PI * 0.5)), tall)
	_round(k, MeshKit.place(Vector3(0.025, 0.008, 0.078), Vector3(0, -0.4, -PI * 0.5)), tall)


## A box of shotgun shells with a few spilled in front.
static func _shells(k: MeshKit, c: Color) -> void:
	k.block(Vector3(0.13, 0.055, 0.085), MeshKit.place(Vector3(0, 0.0275, 0)), Color(0.72, 0.6, 0.38), 0.0, 0.9, 0.003)
	k.block(Vector3(0.131, 0.022, 0.086), MeshKit.place(Vector3(0, 0.0275, 0)), c.darkened(0.2), 0.0, 0.8, 0.001)
	for x in 5:
		for z in 3:
			_shell(k, MeshKit.place(Vector3((x - 2) * 0.024, 0.03, (z - 1) * 0.025)), c)
	_shell(k, MeshKit.place(Vector3(-0.05, 0.011, 0.07), Vector3(0, 0.35, -PI * 0.5)), c)
	_shell(k, MeshKit.place(Vector3(0.03, 0.011, 0.085), Vector3(0, -0.5, -PI * 0.5)), c)


static func _shell(k: MeshKit, x: Transform3D, c: Color) -> void:
	k.lathe([Vector2(0, 0), Vector2(0.0115, 0), Vector2(0.0115, 0.003), Vector2(0.0103, 0.004), Vector2(0.0103, 0.018), Vector2(0.0102, 0.0181), Vector2(0.0102, 0.054), Vector2(0.007, 0.057), Vector2(0, 0.055)], x, BRASS, 0.9, 0.3, 12,
			[BRASS, BRASS, BRASS, BRASS, BRASS, c, c, c, c])


static func _round(k: MeshKit, x: Transform3D, tall: float) -> void:
	var h := 0.032 * tall
	var tip := Color(0.72, 0.4, 0.25)
	k.lathe([Vector2(0, 0), Vector2(0.008, 0), Vector2(0.008, h * 0.75), Vector2(0.006, h * 0.85), Vector2(0.006, h), Vector2(0.0035, h * 1.28), Vector2(0, h * 1.36)], x, BRASS, 0.95, 0.25, 10,
			[BRASS, BRASS, BRASS, tip, tip, tip])


## Structure kits in the world: a strapped bundle of parts.
static func _kit_bundle(k: MeshKit, item: ItemData) -> void:
	var metal := item.structure != null and item.structure.surface == &"metal"
	for i in 6:
		var pos := Vector3(0, 0.03 + (i / 3) * 0.055, (i % 3 - 1) * 0.15)
		if metal:
			k.sheet(Vector3(0.8, 0.045, 0.14), MeshKit.place(pos), Color(0.9, 0.9, 0.92))
		else:
			k.board(Vector3(0.8, 0.045, 0.14), MeshKit.place(pos), Color(1.8, 1.6, 1.35))
	for x: float in [-0.24, 0.24]:
		k.block(Vector3(0.035, 0.125, 0.46), MeshKit.place(Vector3(x, 0.062, 0)), Color(0.75, 0.35, 0.12), 0.0, 0.8, 0.004)
