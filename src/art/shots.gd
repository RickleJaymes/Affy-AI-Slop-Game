## What a shot looks like: a flash at the muzzle, a streak, a casing, a mark where it went in. All of it is used again and again.
class_name Shots
extends Node3D

const STREAKS := 28
const CASINGS := 26
const HOLES := 70

var _flash: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _streak: Array[Dictionary] = []
var _case: Array[Dictionary] = []
var _holes: MultiMeshInstance3D
var _hole := 0
var _next := [0, 0, 0]
var _lit := 0.0
static var now: Shots                ## the one in the world one is in; none when nobody is looking
var _puffs := {}                     ## what flies: ready-made, started again and again
var _splats: MultiMeshInstance3D
var _splat := 0
const SPLATS := 80
var _lit_own := false
static var _meshes := {}


static func _mesh(name: String) -> ArrayMesh:
	if not _meshes.has(name):
		var s := Shape.new(3)
		s.shade = 0.0
		if name == "flash":
			for i in 5:
				var a := TAU * i / 5.0
				var out := Vector3(cos(a), sin(a), 0)
				s.tri(Vector3(0, 0, 0.02) + out.rotated(Vector3.BACK, 0.5) * 0.03, out * (0.12 + 0.05 * (i % 2)) - Vector3(0, 0, 0.1), Vector3(0, 0, 0.02) + out.rotated(Vector3.BACK, -0.5) * 0.03, Color(1.0, 0.72, 0.3))
			s.loft([[Vector3.ZERO, 0.035, 0.035, Color(1, 0.95, 0.75)], [Vector3(0, 0, -0.12), 0.05, 0.05, Color(1, 0.85, 0.5)], [Vector3(0, 0, -0.34), 0.004, 0.004, Color(1, 0.6, 0.2)]], 5)
		else:
			s.box(Vector3(0, 0, -0.5), Vector3(0.024, 0.024, 1.0), Color(1.0, 0.86, 0.55))
		var m := s.commit()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.disable_fog = true
		if name == "streak":
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = 0.55
		m.surface_set_material(0, mat)
		_meshes[name] = m
	return _meshes[name]


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if DisplayServer.get_name() != "headless":
		now = self
		_make_puffs()
	for i in 6:
		_flash.append(_node(_mesh("flash")))
	for i in STREAKS:
		_streak.append({"node": _node(_mesh("streak")), "left": 0.0, "way": Vector3.ZERO, "stop": 0.0, "gone": 0.0, "from": Vector3.ZERO})
	for i in CASINGS:
		_case.append({"node": _node(Props.get_mesh("shell", 1)), "left": 0.0, "v": Vector3.ZERO, "spin": Vector3.ZERO, "floor": 0.0, "kind": 1})
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.78, 0.45)
	_light.omni_range = 9.0
	_light.omni_attenuation = 1.3
	_light.light_specular = 0.05                                  # no glare in the puddles
	_light.light_energy = 0.0
	_light.visible = false
	add_child(_light)
	_holes = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(0.085, 0.085)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.045, 0.045)
	mat.roughness = 1.0
	q.material = mat
	mm.mesh = q
	mm.instance_count = HOLES
	for i in HOLES:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3(0, -90, 0)))
	_holes.multimesh = mm
	_holes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_holes.custom_aabb = AABB(Vector3(-400, -60, -400), Vector3(800, 140, 800))
	add_child(_holes)


func _node(m: Mesh) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.visible = false
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


static func _turn(way: Vector3) -> Basis:
	return Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT)


func _exit_tree() -> void:
	if now == self:
		now = null


## kind: [how many at once, pieces, seconds, size, slowest, quickest, spread, gravity, colour, shiny]
const PUFFS := {
	"blood": [10, 12, 0.5, 0.055, 1.6, 5.2, 26.0, -11.0, Color(0.46, 0.02, 0.025), false],
	"mist": [6, 5, 0.3, 0.13, 0.4, 1.4, 40.0, -1.0, Color(0.4, 0.04, 0.04), false],
	"chips": [10, 6, 0.45, 0.045, 1.5, 4.6, 48.0, -12.0, Color(0.55, 0.52, 0.47), false],
	"dust": [8, 4, 0.5, 0.13, 0.3, 1.0, 50.0, 0.4, Color(0.4, 0.38, 0.36), false],
	"sparks": [8, 8, 0.24, 0.026, 3.5, 9.0, 42.0, -9.0, Color(1.0, 0.8, 0.4), true],
	"smoke": [8, 5, 0.42, 0.055, 0.5, 2.0, 15.0, 0.9, Color(0.42, 0.42, 0.44), false],
}


func _make_puffs() -> void:
	for kind: String in PUFFS:
		var k: Array = PUFFS[kind]
		var s := Shape.new(5)
		if kind == "sparks":
			s.box(Vector3.ZERO, Vector3(0.5, 0.5, 2.6), Color.WHITE)
		else:
			s.rock(Vector3.ZERO, Vector3.ONE, Color.WHITE)
		var mesh := s.commit()
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 1.0
		if k[9]:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if kind in ["smoke", "dust", "mist"]:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color.a = 0.4
		mesh.surface_set_material(0, m)
		var shrink := Curve.new()
		shrink.add_point(Vector2(0, 0.5 if kind in ["smoke", "dust", "mist"] else 1.0))
		shrink.add_point(Vector2(0.45, 1.0))
		shrink.add_point(Vector2(1, 0))
		var all: Array[CPUParticles3D] = []
		for i in int(k[0]):
			var p := CPUParticles3D.new()
			p.mesh = mesh
			p.emitting = false
			p.one_shot = true
			p.amount = k[1]
			p.explosiveness = 0.95
			p.lifetime = k[2]
			p.scale_amount_min = float(k[3]) * 0.45
			p.scale_amount_max = float(k[3]) * 1.3
			p.initial_velocity_min = k[4]
			p.initial_velocity_max = k[5]
			p.spread = k[6]
			p.gravity = Vector3(0, k[7], 0)
			p.color = (k[8] as Color).srgb_to_linear()
			p.scale_amount_curve = shrink
			p.angular_velocity_max = 260.0
			if kind == "sparks":
				p.particle_flag_align_y = false
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(p)
			all.append(p)
		_puffs[kind] = [0, all]
	_splats = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var b := Shape.new(9)
	b.shade = 0.0
	for i in 9:                                                # a blot with fingers
		var a := TAU * i / 9.0
		var c := TAU * (i + 1) / 9.0
		var out := func(x: float, n: int) -> Vector3: return Vector3(cos(x), sin(x), 0) * (0.5 if n % 3 == 0 else 0.26 if n % 3 == 1 else 0.36)
		b.tri(Vector3.ZERO, out.call(a, i), out.call(c, (i + 1) % 9), Color(0.27, 0.012, 0.015))
	var splat := b.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	splat.surface_set_material(0, mat)
	mm.mesh = splat
	mm.instance_count = SPLATS
	for i in SPLATS:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3(0, -90, 0)))
	_splats.multimesh = mm
	_splats.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_splats.custom_aabb = AABB(Vector3(-400, -60, -400), Vector3(800, 140, 800))
	add_child(_splats)


func puff(kind: String, at: Vector3, way: Vector3) -> void:
	if _puffs.is_empty():
		return
	var k: Array = _puffs[kind]
	k[0] = (k[0] + 1) % k[1].size()
	var p: CPUParticles3D = k[1][k[0]]
	p.global_position = at
	p.direction = way
	p.restart()


## A bullet into a body: some comes back out, most goes on, and what is behind it gets painted.
func gore(at: Vector3, way: Vector3, hard: float, head: bool) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(at) > 45.0:
		return
	puff("blood", at, (way + Vector3.UP * 0.25).normalized())
	if head or hard > 0.9 or randf() < 0.35:
		puff("blood", at, (-way * 0.5 + Vector3.UP * 0.7).normalized())
		puff("mist", at, way)
	if randf() > (0.9 if head or hard > 0.9 else 0.4):
		return
	var space := get_world_3d().direct_space_state
	var side := Vector3(randf_range(-1, 1), randf_range(-1, 0.4), randf_range(-1, 1)) * 0.35
	var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + (way + side).normalized() * 3.2, Build.WALLS))
	if h.is_empty():
		h = space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + way * randf_range(0.3, 1.3) + Vector3(0, -2.4, 0), Build.WALLS))
	if not h.is_empty():
		_splat = (_splat + 1) % SPLATS
		_splats.multimesh.set_instance_transform(_splat, Transform3D(_turn(-h.normal) * Basis(Vector3.BACK, randf() * TAU), h.position + h.normal * randf_range(0.008, 0.014)).scaled_local(Vector3(1, randf_range(0.6, 1.0), 1) * randf_range(0.25, 0.6) * (1.3 if head else 1.0)))


func sparks(at: Vector3, way: Vector3) -> void:
	puff("sparks", at, way)


func chips(at: Vector3, normal: Vector3) -> void:
	puff("chips", at, normal)
	puff("dust", at + normal * 0.05, normal)
	if randf() < 0.3:
		puff("sparks", at, normal)


func smoke(at: Vector3, way: Vector3, heavy: float) -> void:
	if heavy > 0.4 or randf() < 0.3:
		puff("smoke", at + way * 0.12, (way + Vector3.UP * 0.15).normalized())


func flash(at: Vector3, way: Vector3, big: float, own := false) -> void:
	_next[0] = (_next[0] + 1) % _flash.size()
	var f := _flash[_next[0]]
	f.visible = true
	f.global_transform = Transform3D(_turn(way) * Basis(Vector3.BACK, randf() * TAU), at).scaled_local(Vector3.ONE * big * randf_range(0.8, 1.15))
	f.set_meta("until", Time.get_ticks_msec() + 42)
	if not own and _light.visible and _lit_own:                     # one's own comes first
		return
	_lit_own = own
	_light.visible = true
	_light.global_position = at + way * 0.3
	_light.light_energy = 2.3 * big
	_lit = 0.055


func streak(from: Vector3, to: Vector3) -> void:
	var d := to - from
	if d.length() < 3.0:
		return
	_next[1] = (_next[1] + 1) % STREAKS
	var s := _streak[_next[1]]
	s.from = from
	s.way = d.normalized()
	s.stop = d.length()
	s.gone = 0.6
	s.left = 1.0
	(s.node as MeshInstance3D).visible = true
	_lay(s)


func _lay(s: Dictionary) -> void:
	var long := minf(5.0, s.stop - s.gone)
	(s.node as MeshInstance3D).global_transform = Transform3D(_turn(s.way), s.from + s.way * s.gone).scaled_local(Vector3(1, 1, maxf(long, 0.05)))


func casing(kind: int, at: Transform3D, ground: float) -> void:
	if kind < 0:
		return
	_next[2] = (_next[2] + 1) % CASINGS
	var c := _case[_next[2]]
	var n: MeshInstance3D = c.node
	n.mesh = Props.get_mesh("shell", 0 if kind == 2 else 1)
	n.visible = true
	n.global_transform = at
	n.scale = Vector3.ONE * [0.7, 1.0, 1.0][kind]
	c.v = at.basis.orthonormalized() * Vector3(randf_range(1.4, 2.4), randf_range(1.4, 2.2), randf_range(0.1, 0.8))
	c.spin = Vector3(randf_range(-20, 20), randf_range(-20, 20), 0)
	c.left = 5.0
	c.floor = ground + 0.012
	c.kind = kind


func hole(at: Vector3, normal: Vector3) -> void:
	_hole = (_hole + 1) % HOLES
	_holes.multimesh.set_instance_transform(_hole, Transform3D(_turn(-normal) * Basis(Vector3.BACK, randf() * TAU), at + normal * 0.006).scaled_local(Vector3.ONE * randf_range(0.7, 1.2)))


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec()
	for f in _flash:
		if f.visible and now > f.get_meta("until"):
			f.visible = false
	_lit -= delta
	_light.light_energy *= exp(-26.0 * delta)
	if _lit <= 0.0 and _light.visible:
		_light.visible = false
	for s in _streak:
		if s.left > 0.0:
			s.gone += delta * 190.0
			if s.gone >= s.stop - 0.2:
				s.left = 0.0
				(s.node as MeshInstance3D).visible = false
			else:
				_lay(s)
	for c in _case:
		if c.left <= 0.0:
			continue
		c.left -= delta
		var n: MeshInstance3D = c.node
		if c.left <= 0.0:
			n.visible = false
			continue
		if c.v == Vector3.ZERO:
			continue
		c.v.y -= 11.0 * delta
		n.global_position += c.v * delta
		n.rotation += c.spin * delta
		if n.global_position.y < c.floor and c.v.y < 0.0:
			n.global_position.y = c.floor
			if c.v.y < -2.2:
				Sound.at("shell_drop", n.global_position, -20.0, 2.5, 0.75 if c.kind == 2 else 1.1)
				c.v = Vector3(c.v.x * 0.4, -c.v.y * 0.3, c.v.z * 0.4)
				c.spin *= 0.5
			else:
				c.v = Vector3.ZERO
				n.rotation = Vector3(0, n.rotation.y, 0)
