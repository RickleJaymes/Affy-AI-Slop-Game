## How far a character's trunk sticks out in every direction, in chest space (origin at the spine joint,
## forward -Z). Measured once from the sculpt, so guns and hands stay out of a big belly and close to a slim one.
class_name TorsoShape
extends RefCounted

const ROWS := 22
const SPOKES := 32
const LOW := -0.45
const STEP := 0.055

static var _known := {}

var _radius := PackedFloat32Array()


static func of(body: CharacterBody) -> TorsoShape:
	if not _known.has(body):
		_known[body] = TorsoShape.new(body)
	return _known[body]


func _init(body: CharacterBody) -> void:
	_radius.resize(ROWS * SPOKES)
	var arrays := body.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each := bones.size() / points.size()
	var origin := body.offset("hips") + body.offset("spine")
	for i in points.size():
		var trunk := 0.0
		for k in each:
			if bones[i * each + k] <= 1:           # hips and spine
				trunk += weights[i * each + k]
		var p := points[i] - origin
		var row := roundi((p.y - LOW) / STEP)
		if trunk < 0.6 or row < 0 or row >= ROWS:
			continue
		var at := row * SPOKES + posmod(roundi(atan2(p.x, -p.z) / TAU * SPOKES), SPOKES)
		_radius[at] = maxf(_radius[at], Vector2(p.x, p.z).length())
	_close_gaps()


## Spokes no vertex fell on take over from their neighbours.
func _close_gaps() -> void:
	for turn in 3:
		var old := _radius.duplicate()
		for row in ROWS:
			for s in SPOKES:
				if old[row * SPOKES + s] == 0.0:
					_radius[row * SPOKES + s] = maxf(old[row * SPOKES + posmod(s - 1, SPOKES)], old[row * SPOKES + posmod(s + 1, SPOKES)])


## Distance from the axis to the skin at height `y`; angle 0 is straight ahead, positive to the right.
func radius(y: float, angle: float) -> float:
	var r := clampf((y - LOW) / STEP, 0.0, ROWS - 1.001)
	var s := fposmod(angle / TAU * SPOKES, SPOKES)
	var row := int(r)
	var spoke := int(s) % SPOKES
	var next := (spoke + 1) % SPOKES
	var a := lerpf(_radius[row * SPOKES + spoke], _radius[row * SPOKES + next], s - int(s))
	var b := lerpf(_radius[(row + 1) * SPOKES + spoke], _radius[(row + 1) * SPOKES + next], s - int(s))
	return lerpf(a, b, r - row)


## How deep a point is inside the trunk, negative outside.
func depth(p: Vector3) -> float:
	return radius(p.y, atan2(p.x, -p.z)) - Vector2(p.x, p.z).length()


static func outward(p: Vector3) -> Vector3:
	var flat := Vector3(p.x, 0, p.z)
	return flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD


## Point on the skin (or `gap` in front of it).
func skin(y: float, angle: float, gap := 0.0) -> Vector3:
	var r := radius(y, angle) + gap
	return Vector3(sin(angle) * r, y, -cos(angle) * r)
