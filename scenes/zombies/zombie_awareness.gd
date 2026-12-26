## How one of the dead finds out about somebody. They see badly and only ahead, but they do see: a figure makes
## one stop and turn its head, then come over, and only when it is certain does it go for them. How long that
## takes depends on distance, light, posture, speed and on how much of the body shows over the cover.
## Losing them again works the same way back: it walks to where it last saw them, looks behind a corner or two,
## and goes back to where it stood. Stateless like the zombie states.
class_name ZombieAwareness

const NOTICES := 0.12                 ## stops and turns its head
const SUSPICIOUS := 0.5               ## comes to look
const CERTAIN := 1.0
const HOLDS := 2.0                    ## seconds an impression lasts before it fades
const FORGETS := 0.16                 ## per second after that
const TELLS := 13.0                    ## metres within which others look up when it moans
const LOOKS := 3                      ## places it searches after losing somebody
const LOOKS_NOISE := 1                ## and after a noise
const DOZING := 0.7                   ## ...and one that stands with its face to the wall
const EDGE_OF_EYE := 0.55             ## share of its field of view that it really looks at
## Head, chest and hips over the feet, standing and crouched. Cover hides one after the other.
const BODY := [[1.62, 0.98], [1.2, 0.68], [0.75, 0.38]]


static func think(z: Zombie, delta: float) -> void:
	if not z.is_unaware():
		z.alarm = 1.0
		z.seen_ago = 0.0
		return
	var before := z.alarm
	if z.can_see_player:
		z.seen_ago = 0.0
		z.alarm = minf(z.alarm + delta / seconds(z), CERTAIN)
	else:
		z.seen_ago += delta
		if z.seen_ago > HOLDS:
			z.alarm = maxf(z.alarm - FORGETS * delta, 0.0)
	if before < NOTICES and z.alarm >= NOTICES and z.manager.take_voice():
		z.play_voice(Zombie.GROANS[z.index % Zombie.GROANS.size()], -5.0)        # the one warning there is


## How far it can make out `p` right now.
static func range_for(z: Zombie, p: Player) -> float:
	var reach := z.data.sight_range
	if z.is_unaware():
		reach *= z.manager.conspicuous(p)
		reach *= DOZING if z.still and z.state_id != &"investigate" else 1.0
	else:
		reach *= 1.3 * z.manager.visibility(p)                      # once it is after somebody it doesn't lose them that easily
	return reach


## How much `p` draws the eye of one that is after nobody yet: a friend who sneaks past doesn't cover for one who runs
## about behind. Smaller is more.
static func distance_for(z: Zombie, p: Player) -> float:
	return z.global_position.distance_to(p.global_position) / clampf(z.manager.conspicuous(p), 0.15, 1.3)


## How much of `p` it sees, 0 to 1: nothing behind its back, nothing through cover.
static func look(z: Zombie, p: Player) -> float:
	var to := p.global_position - z.global_position
	var dist := to.length()
	if dist < touching(z, p) and absf(to.y) < 1.4:
		return 1.0
	if dist > range_for(z, p):
		return 0.0
	var off := rad_to_deg((-z.global_basis.z).angle_to(Vector3(to.x, 0, to.z)))
	if off > z.data.sight_fov * (0.5 if z.is_unaware() else 0.8):
		return 0.0
	var space := z.get_world_3d().direct_space_state
	var eye := z.eye_position()
	var seen := 0.0
	for part: Array in BODY:
		var q := PhysicsRayQueryParameters3D.create(eye, p.global_position + Vector3.UP * lerpf(part[0], part[1], p.crouch_amount), Layers.WORLD | Layers.STRUCTURE)
		if space.intersect_ray(q).is_empty():
			seen += 1.0 / BODY.size()
	return seen * (0.45 if z.is_unaware() and off > z.data.sight_fov * 0.5 * EDGE_OF_EYE else 1.0)


## So close that it feels them, whichever way it looks. Crouched, one can stand right behind it.
static func touching(z: Zombie, p: Player) -> float:
	if not z.is_unaware():
		return 1.4
	if p.crouching:
		return 0.5
	return 1.9 if p.is_sprinting else 1.3 if p.get_horizontal_speed() > 1.0 else 0.8


## How long it has to look at whom it sees until it is certain.
static func seconds(z: Zombie) -> float:
	var p := z.player()
	var share := clampf(z.distance_to_player() / maxf(range_for(z, p), 1.0), 0.0, 1.0)
	var t := lerpf(0.4, 4.2, pow(share, 1.3)) / maxf(z.seen_share, 0.15)
	if p.crouching:
		t *= 1.25
	elif p.is_sprinting:
		t *= 0.65
	if z.state_id == &"investigate":
		t *= 0.6
	return t / maxf(p.role.mult(&"visibility"), 0.1)


## Whoever it saw or heard isn't here: tries a few places around, then goes back to where it stood.
static func search(z: Zombie) -> bool:
	if z.searches <= 0:
		return false
	z.searches -= 1
	var at := z.last_known + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(3.0, 8.0)
	z.move_to(Ground.nearest(z.manager.nav_map, at), lerpf(z.data.wander_speed, z.data.chase_speed, 0.35))
	return true
