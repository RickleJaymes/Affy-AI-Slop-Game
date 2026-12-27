## What the wind and the panic left behind: leaves in the gutters, paper, cans, clothes, old blood.
## Flat scraps in their own small meshes that are only drawn near the player.
extends RefCounted

const LEAVES: Array[Color] = [Color(0.2, 0.1, 0.035), Color(0.27, 0.16, 0.05), Color(0.14, 0.09, 0.04), Color(0.3, 0.13, 0.03)]
const PAPER: Array[Color] = [Color(0.5, 0.48, 0.42), Color(0.42, 0.4, 0.34), Color(0.36, 0.38, 0.4), Color(0.5, 0.42, 0.24)]
const CLOTH: Array[Color] = [Color(0.18, 0.06, 0.05), Color(0.06, 0.09, 0.15), Color(0.16, 0.15, 0.12)]

var k: RefCounted
var rng := RandomNumberGenerator.new()


func build(l: RefCounted) -> void:
	k = l.k
	rng.seed = 77           # its own dice, so the rest of the town stays as it is
	k.begin("Litter", Transform3D.IDENTITY)
	# Gutters of Main Street and the cross street
	for i in 74:
		var along := rng.randf_range(-105, 105)
		_heap(Vector3(along, 0.0, 3.7 * (1 if i % 2 else -1)), Vector2(1.5, 0.35), 9)
	for i in 34:
		_heap(Vector3(3.7 * (1 if i % 2 else -1), 0.0, rng.randf_range(-46, 90)), Vector2(0.35, 1.5), 9)
	# Against the walls of every building
	for f in l.b.footprints:
		var r := Basis(Vector3.UP, f.yaw)
		for i in 5:
			var side := i % 4
			var half: Vector2 = f.size * 0.5 + Vector2(0.45, 0.45)
			var at := Vector3(half.x * (1 if side == 0 else -1), 0, rng.randf_range(-half.y, half.y)) if side < 2 else Vector3(rng.randf_range(-half.x, half.x), 0, half.y * (1 if side == 2 else -1))
			_heap(f.pos * Vector3(1, 0, 1) + r * at, Vector2(0.7, 0.7), 8)
	# Loose in the streets
	for i in 170:
		var on_main := i % 3 != 0
		var spot := Vector3(rng.randf_range(-105, 105), 0, rng.randf_range(-6.5, 6.5)) if on_main else Vector3(rng.randf_range(-6.5, 6.5), 0, rng.randf_range(-48, 90))
		_scrap(spot, i)
	for i in 34:
		var spot := Vector3(rng.randf_range(-80, 80), 0, rng.randf_range(-4, 4)) if i % 2 else Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-46, 60))
		_blood(spot)


static func ground(at: Vector3) -> float:
	var side := absf(at.z) > 4.05 and absf(at.z) < 7.2 and absf(at.x) > 5.0 and absf(at.x) < 73.0
	var cross := absf(at.x) > 4.05 and absf(at.x) < 7.2 and absf(at.z) > 7.2 and at.z > -46.0 and at.z < 41.0
	return 0.068 if side or cross else 0.032


func _heap(at: Vector3, spread: Vector2, count: int) -> void:
	for i in count:
		var p := at + Vector3(rng.randfn(0.0, 0.5) * spread.x, 0, rng.randfn(0.0, 0.5) * spread.y)
		if rng.randf() < 0.82:
			_flat(p, Vector2(0.055, 0.09) * rng.randf_range(0.7, 1.5), LEAVES[rng.randi() % LEAVES.size()], 0.5)
		else:
			_flat(p, Vector2(0.15, 0.2), PAPER[rng.randi() % PAPER.size()], 0.25)


func _scrap(at: Vector3, i: int) -> void:
	match i % 5:
		0, 1:
			_flat(at, Vector2(0.21, 0.29), PAPER[rng.randi() % PAPER.size()], 0.12)
		2:
			var a := rng.randf() * TAU
			var c := at + Vector3.UP * (ground(at) + 0.03)
			k.pipe(c, c + Vector3(cos(a), 0, sin(a)) * 0.115, 0.032, "litter", [Color(0.3, 0.05, 0.04), Color(0.32, 0.33, 0.34), Color(0.05, 0.14, 0.1)][rng.randi() % 3], 7)
		3:                  # something somebody was wearing
			var tint := CLOTH[rng.randi() % CLOTH.size()]
			for j in 3:
				_flat(at + Vector3(rng.randf_range(-0.16, 0.16), 0, rng.randf_range(-0.16, 0.16)), Vector2(0.34, 0.42), tint * rng.randf_range(0.8, 1.2), 0.16)
		4:
			_heap(at, Vector2(0.9, 0.9), 6)


## One bent sheet: two triangles folded along the diagonal.
func _flat(at: Vector3, size: Vector2, tint: Color, curl: float) -> void:
	var b := Basis(Vector3.UP, rng.randf() * TAU)
	var c := Vector3(at.x, ground(at) + rng.randf_range(0.0, 0.012), at.z)
	var lift := size.x * curl * rng.randf()
	var q: Array[Vector3] = [c + b * Vector3(-size.x, 0, size.y) * 0.5, c + b * Vector3(size.x, lift * 2.0, size.y) * 0.5, c + b * Vector3(size.x, 0, -size.y) * 0.5, c + b * Vector3(-size.x, lift * 2.0, -size.y) * 0.5]
	k.polygon(q, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO] as Array[Vector2], "litter", tint, [1.0, 1.0, 1.0, 1.0], Vector3.UP, Vector3.RIGHT)


## A dried pool with a few drops around it, worn like the road paint.
func _blood(at: Vector3) -> void:
	var c := Vector3(at.x, ground(at) - 0.006, at.z)
	var red := Color(0.05, 0.007, 0.005, 0.92)
	var yaw := rng.randf() * TAU
	k.stain(c, Vector2.ONE * rng.randf_range(1.3, 2.7), yaw, rng.randi() % 4, red)
	match rng.randi() % 3:
		0:                      # somebody crawled, or was dragged
			var way := Vector3(cos(yaw), 0, -sin(yaw))
			for i in rng.randi_range(3, 7):
				var p := c + way * (0.7 + i * 0.75)
				k.stain(Vector3(p.x, ground(p) - 0.006, p.z), Vector2(1.5, rng.randf_range(0.35, 0.6)), yaw + rng.randf_range(-0.15, 0.15), rng.randi() % 4, Color(red, 0.85 - i * 0.09))
		1:
			for i in 3:
				var p := c + Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6))
				k.stain(Vector3(p.x, ground(p) - 0.006, p.z), Vector2.ONE * rng.randf_range(0.4, 0.9), rng.randf() * TAU, rng.randi() % 4, red)
