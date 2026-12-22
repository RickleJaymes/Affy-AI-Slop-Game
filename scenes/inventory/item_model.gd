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
	if not _cache.has(item.id):
		var kit := MeshKit.new()
		_shape(kit, item)
		_cache[item.id] = kit.commit()
	return _cache[item.id]


static func _shape(k: MeshKit, item: ItemData) -> void:
	var c := item.color
	match item.icon:
		ItemData.Icon.BULLETS:
			_ammo(k, c, 1.55 if item.id == &"rifle_ammo" else 0.8)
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
