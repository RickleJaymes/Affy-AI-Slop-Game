## A doorway that was there yesterday: fresh bricks from the sill to the lintel. In some of them is somebody.
class_name BrickedUp
extends Node3D

const COURSE := 0.083
const LONG := 0.245
const DEEP := 0.26
const BREAK := preload("res://assets/audio/generated/structure_break.wav")

var size := Vector2(1.2, 2.25)
var number := 0
var body := false                     ## host: somebody is in there
var broken := false

var _solid := StaticBody3D.new()
var _wall: MeshInstance3D

static var _look: StandardMaterial3D


func _ready() -> void:
	add_to_group("bricked_up")
	_solid.collision_layer = Layers.WORLD
	_solid.collision_mask = 0
	_solid.set_meta(&"surface", &"concrete")
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, size.y, DEEP)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = size.y * 0.5
	_solid.add_child(cs)
	add_child(_solid)
	_wall = _lay()


## One mesh with every brick in it, each a little off.
func _lay() -> MeshInstance3D:
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = number * 7919 + 13
	k.block(Vector3(size.x, size.y, DEEP - 0.03), MeshKit.place(Vector3(0, size.y * 0.5, 0)), Color(0.3, 0.29, 0.27), 0.0, 0.98, 0.001)      # mortar
	var rows := int(size.y / COURSE)
	for r in rows:
		var x := -size.x * 0.5 - (LONG * 0.5 if r % 2 else 0.0)
		var proud := 0.008 if r % 3 == 2 else 0.0             # "I always leave the third course a little proud."
		while x < size.x * 0.5:
			var from := maxf(x, -size.x * 0.5)
			var to := minf(x + LONG - 0.012, size.x * 0.5)
			if to - from > 0.03:
				k.block(Vector3(to - from, COURSE - 0.012, DEEP + proud + rng.randf_range(-0.006, 0.006)), MeshKit.place(Vector3((from + to) * 0.5, (r + 0.5) * COURSE, 0)),
						Color(0.36, 0.13, 0.085) * rng.randf_range(0.65, 1.15), 0.0, 0.95, 0.002)
			x += LONG
	return k.instance(self, Vector3.ZERO, 70.0)


## From the inside out.
func burst() -> void:
	if broken:
		return
	broken = true
	_solid.queue_free()
	_wall.queue_free()
	AudioManager.play_3d(BREAK, global_position + Vector3.UP, 5.0, 0.05, 12.0, 90.0, 0.7)
	SkillFx.dust(self, global_position + Vector3.UP * 0.8, 3.0)
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	for i in 60:
		k.block(Vector3(LONG, 0.07, 0.11), MeshKit.place(Vector3(rng.randf_range(-size.x, size.x) * 0.6, rng.randf_range(0.03, 0.12), rng.randf_range(-1.1, 1.1)), Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, 0)),
				Color(0.36, 0.13, 0.085) * rng.randf_range(0.65, 1.15), 0.0, 0.95, 0.002)
	k.instance(self, Vector3.ZERO, 50.0)
