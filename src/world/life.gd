## What lives in a maze besides the dead: crows and rats that mind people, things in the air, sounds from far off.
## Everybody has their own; nothing here matters to the game.
class_name Life
extends Node3D

const AIR := [[Color(0.72, 0.55, 0.2), 0.07, 70, 0.5], [Color(0.75, 0.6, 0.5), 0.025, 60, 0.25], [Color(0.6, 0.62, 0.4), 0.06, 40, 0.5], [Color(0.6, 0.95, 0.9), 0.02, 50, 0.1], [Color(1.0, 0.45, 0.15), 0.035, 90, -0.35]]
const FAR := [["zombie_groan_2", "wings", "place", "wood_snap"], ["structure_break", "zombie_groan_3", "door"], ["door", "zombie_groan_1", "bottle"], ["zombie_groan_4", "structure_break", "door"], ["structure_break", "wail", "zombie_groan_3"]]

var world: World
var _all: Array[Dictionary] = []
var _next := 12.0
var _air: CPUParticles3D
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func setup(w: World) -> void:
	world = w
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	var zone := w.zone
	for i in 26:
		var crow := zone != 3 and (zone != 1 or i % 3 == 0) and i % 4 != 0
		var n := Node3D.new()
		var m := MeshInstance3D.new()
		m.mesh = Critters.crow() if crow else Critters.rat()
		n.add_child(m)
		var wings := []
		if crow:
			for side: float in [-1.0, 1.0]:
				var g := MeshInstance3D.new()
				g.mesh = Critters.wing()
				g.scale.x = side
				g.position = Vector3(side * 0.05, 0.14, 0)
				g.visible = false
				n.add_child(g)
				wings.append(g)
		add_child(n)
		var c := {"node": n, "wings": wings, "crow": crow, "fly": Vector3.ZERO, "wait": 0.0, "goal": Vector3.ZERO}
		_all.append(c)
		_settle(c)
	var a: Array = AIR[zone]
	_air = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(a[1], a[1] * 0.7)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = a[0]
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if zone in [3, 4] else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = mat
	_air.mesh = q
	_air.amount = a[2]
	_air.lifetime = 7.0
	_air.preprocess = 7.0
	_air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_air.emission_box_extents = Vector3(11, 3.5, 11)
	_air.direction = Vector3(1, -a[3], 0.3)
	_air.spread = 30.0
	_air.gravity = Vector3(0, -a[3] * 0.3, 0)
	_air.initial_velocity_min = 0.2
	_air.initial_velocity_max = 0.9
	_air.angular_velocity_min = -160.0
	_air.angular_velocity_max = 160.0
	_air.angle_max = 360.0
	_air.particle_flag_rotate_y = true
	_air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_air)


## Somewhere out of sight.
func _settle(c: Dictionary) -> void:
	var plan := world.plan
	for i in 20:
		var cell := _rng.randi() % (plan.size * plan.size)
		var at := plan.middle(cell) + Vector3(_rng.randf_range(-2.0, 2.0), 0, _rng.randf_range(-2.0, 2.0))
		if plan.tiles.is_point_solid(plan.tile(at)) or world.player and world.player.position.distance_to(at) < 14.0:
			continue
		c.node.position = at
		c.node.rotation = Vector3(0, _rng.randf() * TAU, 0)
		c.fly = Vector3.ZERO
		for g: Node3D in c.wings:
			g.visible = false
		return


func _process(delta: float) -> void:
	_t += delta
	var eye := world.eye()
	_air.position = Vector3(eye.x, maxf(eye.y + 1.0, 2.5), eye.z)
	for c in _all:
		var n: Node3D = c.node
		var d := n.position.distance_to(eye)
		n.visible = d < 45.0
		if c.fly != Vector3.ZERO:
			n.position += c.fly * delta
			if c.crow:
				c.fly.y = minf(c.fly.y + delta * 3.0, 5.0)
				for i in 2:
					(c.wings[i] as Node3D).rotation.z = sin(_t * 19.0) * 0.9 * (1.0 if i else -1.0)
				if n.position.y > 32.0:
					_settle(c)
			elif world.plan.tiles.is_point_solid(world.plan.tile(n.position)):    # a hole in the wall somewhere
				_settle(c)
			continue
		if d > 30.0:
			continue
		var near := world.nearest_person(n.position)
		if n.position.distance_to(near) < (4.5 if c.crow else 3.4):
			var away := (n.position - near) * Vector3(1, 0, 1)
			away = away.normalized().rotated(Vector3.UP, _rng.randf_range(-0.6, 0.6))
			c.fly = away * (3.2 if c.crow else 4.6) + (Vector3.UP * 2.2 if c.crow else Vector3.ZERO)
			n.rotation = Vector3(0, atan2(-away.x, -away.z), 0)
			for g: Node3D in c.wings:
				g.visible = true
			Sound.at("wings" if c.crow else "squeak", n.position, -16.0 if c.crow else -20.0, 3.0, 1.0 if c.crow else 1.9)
			continue
		c.wait -= delta                                   # a peck, a hop, a look round
		if c.wait <= 0.0:
			c.wait = _rng.randf_range(0.6, 3.0)
			n.rotation.y += _rng.randf_range(-1.0, 1.0)
			n.rotation.x = 0.35 if c.crow and _rng.randf() < 0.5 else 0.0
	_next -= delta
	if _next <= 0.0:
		_next = _rng.randf_range(14.0, 34.0)
		var a := _rng.randf() * TAU
		var what: String = FAR[world.zone].pick_random()
		if what != "place":
			Sound.at(what, eye + Vector3(cos(a), 0.1, sin(a)) * _rng.randf_range(28, 45), 1.0, 9.0, _rng.randf_range(0.6, 0.9))
