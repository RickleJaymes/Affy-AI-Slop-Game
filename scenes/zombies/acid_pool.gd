## Acid on the ground: eats at the player while they stand in it.
class_name AcidPool
extends Node3D

const TICK := 0.5

var _radius := 1.5
var _damage := 8.0        # per second
var _left := 5.0
var _tick := 0.3
var _decal := Decal.new()
var _steam: GPUParticles3D

static var _stain: ImageTexture
static var _glow: ImageTexture      # the same, black around it: decals ignore the alpha of light


static func create(parent: Node3D, at: Vector3, radius: float, damage: float, seconds: float) -> void:
	var hit := parent.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, at + Vector3.DOWN * 3.0, Layers.WORLD | Layers.STRUCTURE))
	if hit.is_empty():
		return
	var p := AcidPool.new()
	p._radius = radius
	p._damage = damage
	p._left = seconds
	p.position = parent.to_local(hit.position)
	parent.add_child(p)


func _ready() -> void:
	if _stain == null:
		_paint()
	_decal.texture_albedo = _stain
	_decal.texture_emission = _glow
	_decal.emission_energy = 0.3
	_decal.size = Vector3(_radius * 2.3, 0.8, _radius * 2.3)
	_decal.rotation.y = randf() * TAU
	_decal.cull_mask = 3
	add_child(_decal)
	_steam = SkillFx.vapour(_radius * 0.8, 10)
	add_child(_steam)


func _physics_process(delta: float) -> void:
	_left -= delta
	_tick -= delta
	_decal.modulate.a = clampf(_left + 1.0, 0.0, 1.0)
	if _left <= 0.0:
		_steam.emitting = false
		if _left < -2.0:
			queue_free()
	elif _tick <= 0.0:
		_tick = TICK
		# Everybody looks after themselves: the pool lies here on every screen.
		var player := Party.me(get_tree())
		var to := player.global_position - global_position
		if absf(to.y) < 0.7 and Vector2(to.x, to.z).length() < _radius and player.is_on_floor():
			player.health.take_damage(DamageInfo.create(_damage * ZombieManager.fury * TICK, DamageInfo.Type.ZOMBIE, player.global_position, Vector3.UP, null))


## Ragged green puddle.
static func _paint() -> void:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var light := Image.create(128, 128, false, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.045
	for y in 128:
		for x in 128:
			var p := (Vector2(x, y) - Vector2(64, 64)) / 64.0
			var edge := p.length() + noise.get_noise_2d(x, y) * 0.35
			var a := 1.0 - smoothstep(0.72, 0.82, edge)
			var bubble := smoothstep(0.25, 0.4, noise.get_noise_2d(x * 3.0 + 90.0, y * 3.0))
			var c := Color(0.22 + bubble * 0.25, 0.36 + bubble * 0.35, 0.03, a * 0.85)
			img.set_pixel(x, y, c)
			light.set_pixel(x, y, Color(c.r * a, c.g * a, c.b * a))
	_stain = ImageTexture.create_from_image(img)
	_glow = ImageTexture.create_from_image(light)
