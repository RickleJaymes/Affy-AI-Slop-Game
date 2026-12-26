## How well somebody can be made out where they are: how much light falls on them, how they hold themselves, how fast
## they move, and whether they press up against something. Worked out from the place alone, so every computer in a
## game with friends comes to the same answer. Whether anything is in the way is up to each of the dead (ZombieAwareness).
class_name Exposure

const SUNLIT := 1.0
const SHADE := 0.45                   ## out of the sun, below the open sky
const ROOM := 0.1                     ## indoors, far from any window
const DARKEST := 0.42                 ## of its range at which one of them still makes out somebody in the dark
const SKY := 9.0                      ## metres up to where a roof counts
const LAMPS := &"lamp"                ## group of every light that gives somebody away
const LAMP_FULL := 2.0                ## energy from which on a lamp is as good as it gets
const LAMP_MOST := 0.85               ## of the dark that one can take away
const LOW := 0.55                     ## crouched
const STILL := 0.85                   ## not moving at all
const RUNNING := 1.3
const TUCKED := 0.82                  ## crouched against a wall, a car, a counter
const TUCK_REACH := 0.95
const FULL := 1.3                     ## of the above that fills the gauge


## 0 dark to 1 in the sun.
static func light_at(who: Player, clock: DayNight) -> float:
	var at := who.global_position + Vector3.UP * lerpf(1.1, 0.7, who.crouch_amount)
	var space := who.get_world_3d().direct_space_state
	var day := SUNLIT
	if clock:
		if _blocked(space, at, DayNight.SUN_AT_FOUR.normalized() * 170.0):
			var open := 0.0
			for i in 5:                    # straight up, and out of windows and doors
				var way := Vector3.UP if i == 4 else Vector3(0, 0.62, -1).rotated(Vector3.UP, PI * (0.25 + 0.5 * i)).normalized()
				open += 0.0 if _blocked(space, at, way * SKY) else 0.2
			day = lerpf(ROOM, SHADE, open)
		day *= 1.0 - 0.9 * clock.darkness
	return 1.0 - (1.0 - clampf(day, 0.0, 1.0)) * _left_dark(who, at, space)


## What all the lamps around leave of the dark, 0..1.
static func _left_dark(who: Player, at: Vector3, space: PhysicsDirectSpaceState3D) -> float:
	var dark := 1.0
	for l: Light3D in who.get_tree().get_nodes_in_group(LAMPS):
		if not l.is_visible_in_tree():
			continue
		var to := at - l.global_position
		var spot := l as SpotLight3D
		var reach := spot.spot_range if spot else (l as OmniLight3D).omni_range
		var far := to.length()
		if far >= reach or spot and rad_to_deg((-l.global_basis.z).angle_to(to)) > spot.spot_angle:
			continue
		if _blocked(space, l.global_position + to * minf(0.3 / maxf(far, 0.01), 0.9), to * 0.9):
			continue
		dark *= 1.0 - LAMP_MOST * clampf(l.light_energy / LAMP_FULL, 0.0, 1.0) * pow(1.0 - far / reach, 0.8)
	return dark


## Pressed up against something at least waist-high.
static func tucked(who: Player) -> bool:
	if who.crouch_amount < 0.5:
		return false
	var space := who.get_world_3d().direct_space_state
	for i in 8:
		if _blocked(space, who.global_position + Vector3.UP * 0.7, Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0) * TUCK_REACH):
			return true
	return false


## What light leaves of the range they see at.
static func seen_in(light: float) -> float:
	return lerpf(DARKEST, 1.0, light)


## What posture, speed and cover leave of it.
static func outline(who: Player, is_tucked: bool) -> float:
	var speed := who.get_horizontal_speed()
	var moves := lerpf(STILL, 1.0, clampf(speed / who.walk_speed, 0.0, 1.0))
	if speed > who.walk_speed:
		moves = lerpf(1.0, RUNNING, clampf(inverse_lerp(who.walk_speed, who.sprint_speed, speed), 0.0, 1.0))
	return moves * lerpf(1.0, LOW, who.crouch_amount) * (TUCKED if is_tucked else 1.0)


static func _blocked(space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3) -> bool:
	return not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way, Layers.WORLD | Layers.STRUCTURE)).is_empty()
