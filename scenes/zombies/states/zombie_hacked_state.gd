## Lapper has the password: for a while it goes for its own kind, and they go for it. Then it crashes.
class_name ZombieHackedState
extends ZombieState

const SIGHT := 20.0
const ARM := 1.9                ## metres
const SWING := 0.75             ## seconds per blow
const CLEAVE := 3               ## bodies per blow
const CALL := 9.0               ## others this close come and look
const CALL_EVERY := 1.2


func enter(z: Zombie) -> void:
	z.stop()
	z.prey = null
	z.attack_landed = true
	z.state_time = SWING
	z.play_voice(Zombie.ALERT_SOUND)
	HackMark.put(z)


func exit(z: Zombie) -> void:
	z.prey = null


func think(z: Zombie, delta: float) -> void:
	z.call_wait -= delta
	var others := z.manager.alive_zombies()
	if z.call_wait <= 0.0:
		z.call_wait = CALL_EVERY
		for o in others:
			if not o.is_hacked() and not o.data.boss and o.global_position.distance_to(z.global_position) < CALL:
				o.lure(z.global_position, CALL_EVERY * 1.6)
	if not _is_prey(z, z.prey):
		z.prey = null
		var nearest := SIGHT
		for o in others:
			var d := o.global_position.distance_to(z.global_position)
			if d < nearest and _is_prey(z, o):
				nearest = d
				z.prey = o
	if z.prey == null:
		var p := z.player()                       # nobody left: heels
		if z.distance_to_player() > 4.0:
			z.move_to(p.global_position, z.data.chase_speed)
		else:
			z.stop()
	elif z.prey.global_position.distance_to(z.global_position) < ARM * 0.75:
		z.stop()
		if z.state_time >= SWING:
			z.state_time = 0.0
			z.attack_landed = false
			z.entries += 1                        # so that guests see every blow
	elif z.prey.global_position.distance_to(z.global_position) < 5.0:
		z.move_directly_to(z.prey.global_position, z.data.chase_speed * 1.25)
	else:
		z.move_to(z.prey.global_position, z.data.chase_speed * 1.25)


func tick(z: Zombie, delta: float) -> void:
	z.hacked -= delta
	if z.hacked <= 0.0:
		z.crash()
		return
	pose(z, delta)
	if z.attack_landed or not is_instance_valid(z.prey):
		return
	z.face(z.prey.global_position, delta * 2.0)
	if z.state_time >= SWING * 0.45:
		z.attack_landed = true
		_strike(z)


## Also how it looks at a guest's.
static func pose(z: Zombie, delta: float) -> void:
	z.model.animate(delta, z.flat_speed(), 1.0)
	if z.state_time < SWING:
		z.model.pose_attack(z.state_time / SWING, 0.45)


func _is_prey(z: Zombie, o: Zombie) -> bool:
	return o != null and o != z and o.is_alive() and not o.is_hacked() and absf(o.global_position.y - z.global_position.y) < 2.0


func _strike(z: Zombie) -> void:
	var left := CLEAVE
	for o in z.manager.alive_zombies():
		var to := o.global_position - z.global_position
		if left == 0 or to.length() > ARM or not _is_prey(z, o) or (o != z.prey and to.normalized().dot(-z.global_basis.z) < 0.2):
			continue
		left -= 1
		var at := o.global_position + Vector3.UP * 1.2 * o.data.height_scale
		o.note_hitter(z.hacker)
		var info := DamageInfo.create(z.hack_power, DamageInfo.Type.MELEE, at, to.normalized(), null)
		info.impulse = 3.0
		var dealt := o.health.take_damage(info)
		Fx.impact(at, -to.normalized(), &"flesh", false)
		if z.hacker == Net.my_id():
			Fx.damage_number(at, dealt, false, not o.is_alive())
		if o.is_alive() and not o.data.boss:
			o.stagger()
