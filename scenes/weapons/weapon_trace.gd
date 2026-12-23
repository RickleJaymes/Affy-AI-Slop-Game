## Static hit-detection helpers shared by hitscan and melee attacks.
class_name WeaponTrace

const LEAN := 0.6            ## how far a shot may come from beside the shoulder
const LEAN_WITHIN := 1.6     ## when a wall this close blocks the straight way


## Raycast that hits world geometry, structures and hitbox areas.
static func ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID] = []) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, Layers.SHOT_MASK, exclude)
	q.collide_with_areas = true
	q.hit_back_faces = false
	return space.intersect_ray(q)


## Fires a shot along `dir` from the camera, then re-checks from the shoulder so cover
## between the character and the target still blocks (classic third-person fix).
## Returns { position, normal, collider } or an empty dictionary on a miss (position = max range).
static func hitscan(space: PhysicsDirectSpaceState3D, camera_origin: Vector3, dir: Vector3,
		shoulder: Vector3, max_range: float, exclude: Array[RID]) -> Dictionary:
	# Start the camera ray level with the character so nothing behind the player is hit.
	var start := camera_origin + dir * maxf((shoulder - camera_origin).dot(dir), 0.0)
	var cam_hit := ray(space, start, start + dir * max_range, exclude)
	var target: Vector3 = cam_hit.position if cam_hit else start + dir * max_range
	var to_target := target - shoulder
	if to_target.length() < 0.05:
		return cam_hit
	var shoulder_hit := ray(space, shoulder, target + to_target.normalized() * 0.05, exclude)
	if shoulder_hit and not shoulder_hit.collider is Hitbox and shoulder.distance_to(shoulder_hit.position) < LEAN_WITHIN:
		# Right behind a corner or a post the camera sees past: lean out towards the camera.
		var aside := camera_origin - shoulder
		aside = (aside - dir * aside.dot(dir)).limit_length(LEAN)
		if not ray(space, shoulder, shoulder + aside, exclude):
			var leaning := ray(space, shoulder + aside, target + to_target.normalized() * 0.05, exclude)
			if not leaning or leaning.position.distance_to(target) < 0.3 or leaning.collider is Hitbox:
				shoulder_hit = leaning
	if shoulder_hit:
		return shoulder_hit
	return {"position": target, "normal": -dir, "collider": null, "miss": true}


## Hitboxes within `reach` of `origin` and inside a horizontal cone around `facing`.
## Returns the best hitbox per HealthComponent (one hit per target).
static func melee_targets(space: PhysicsDirectSpaceState3D, origin: Vector3, facing: Vector3,
		reach: float, arc_degrees: float) -> Array[Hitbox]:
	var shape := SphereShape3D.new()
	shape.radius = reach
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, origin)
	q.collision_mask = Layers.HITBOX
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var flat_facing := Vector3(facing.x, 0, facing.z).normalized()
	var best := {}   # HealthComponent -> Hitbox
	for result in space.intersect_shape(q, 128):
		var hb := result.collider as Hitbox
		if hb == null or hb.health == null or hb.health.is_dead():
			continue
		var to := hb.global_position - origin
		var flat := Vector3(to.x, 0, to.z)
		if flat.length() > 0.3 and rad_to_deg(flat_facing.angle_to(flat.normalized())) > arc_degrees * 0.5:
			continue
		# No hitting through walls.
		var block := PhysicsRayQueryParameters3D.create(origin, hb.global_position, Layers.WORLD | Layers.STRUCTURE)
		if space.intersect_ray(block):
			continue
		# Prefer body hits for sweeps; headshots come from the aimed check in MeleeAttack.
		if not best.has(hb.health) or (best[hb.health].is_head and not hb.is_head):
			best[hb.health] = hb
	var out: Array[Hitbox] = []
	out.assign(best.values())
	out.sort_custom(func(a: Hitbox, b: Hitbox) -> bool:
		return a.global_position.distance_squared_to(origin) < b.global_position.distance_squared_to(origin))
	return out
