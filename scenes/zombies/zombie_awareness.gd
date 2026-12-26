## How sure a zombie is that somebody is there. Seeing a figure makes it suspicious first: it turns its head,
## then comes to look, and only when it is certain does it scream and run. The closer, faster and better lit
## somebody is, the shorter that takes. Stateless like the zombie states.
class_name ZombieAwareness

const SUSPICIOUS := 0.45              ## goes to look
const CERTAIN := 1.0
const FORGETS := 0.09                 ## per second
const TELLS := 15.0                   ## metres within which the others hear it scream
const LOOKS := 4                      ## places it searches after losing somebody
const LOOKS_NOISE := 2                ## and after a noise


static func think(z: Zombie, delta: float) -> void:
	if not z.is_unaware():
		z.alarm = 1.0
		return
	if z.can_see_player:
		z.alarm = minf(z.alarm + speed(z) * delta, CERTAIN)
	else:
		z.alarm = maxf(z.alarm - FORGETS * delta, 0.0)


## How fast it becomes certain of whom it sees, per second.
static func speed(z: Zombie) -> float:
	var p := z.player()
	var reach := maxf(z.data.sight_range * z.manager.visibility(p), 1.0)
	var near := clampf(1.0 - z.distance_to_player() / reach, 0.0, 1.0)
	var s := lerpf(0.35, 3.2, near * near)
	var pace := p.get_horizontal_speed()
	if p.crouching:
		s *= 0.4
	elif p.is_sprinting:
		s *= 1.6
	if pace < 0.5:
		s *= 0.65
	if z.state_id == &"investigate":
		s *= 1.5
	return s * p.role.mult(&"visibility")


## Whoever it saw or heard isn't here: tries a few places around, then goes back to its thoughts.
static func search(z: Zombie) -> bool:
	if z.searches <= 0:
		return false
	z.searches -= 1
	var at := z.last_known + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(3.0, 9.0)
	z.move_to(Ground.nearest(z.manager.nav_map, at), lerpf(z.data.wander_speed, z.data.chase_speed, 0.35))
	return true
