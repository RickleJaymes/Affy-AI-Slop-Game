## One of the dead. The host decides what it does (horde.gd); this shows it, here and at everybody else's.
class_name Dead
extends Node3D

## GRAB: reaching for somebody. GRIP: has them. CHARGE: a warm one roars, then runs. FLOOR: knocked over, gets up again unless finished.
enum {IDLE, WANDER, LOOK, CHASE, WINDUP, RECOVER, STAGGER, STILL, DOWN, SLEEP, FEED, RISE, GRAB, GRIP, CHARGE, FLOOR}

const KINDS: Array[StringName] = [&"dummy", &"dont_know", &"pretender", &"warm", &"dukes"]
## health, walk, chase, lunge, damage, wind-up
const STATS := [[135.0, 0.7, 2.0, 5.0, 28, 0.6], [135.0, 0.6, 2.2, 5.0, 28, 0.6], [110.0, 0.0, 3.6, 4.5, 32, 0.42], [190.0, 0.9, 2.6, 6.0, 38, 0.5], [99999.0, 0.9, 2.7, 6.0, 50, 0.6]]
const RISING := 1.7               ## seconds until one that lay there is on its feet
const HOLD := {WINDUP: 0.6, RECOVER: 0.9, STAGGER: 1.0}
const GRAB_TIME := 0.95           ## from the arms going up until they close
const ROAR := 0.75                ## a charge is announced this long
const RUSH := 1.0                 ## and lasts this long
const FLOORED := 5.0              ## lies there until it gets up again

var id := 0
var kind := 0
var look := 0
var state := IDLE
var since := 0.0                 ## seconds in this state
var hp := 100.0
var body := Body.new()
# Host only:
var home := 0
var goal := Vector3.ZERO
var way := PackedVector2Array()
var next_think := 0.0
var aware := 0.0
var prey := 0                    ## peer id
var lost := 0.0
var speed := 0.0
var turned := false              ## a Don't-Know that knows now
var struck := false
var penned := false              ## behind a fence: it wakes, it reaches, it gets nowhere
var doomed := false              ## somebody is on it with a knife
var bed := false                 ## one of those that lie down again
var lit := 0.0                   ## how long a torch has been on it
var slot_time := 0.0
var hold := 1.0                  ## how long this stagger lasts
var shoved := -99.0              ## when it was last thrown off balance by a shove, in seconds of play
var grit := 0                    ## light blows it has taken in a row; the third doesn't stop it any more
var last_hit := -99.0
var chain := 0                   ## swings still to come after this one
var pause := 0.9                 ## how long it takes to recover from the last one
var rose := false                ## has been on the floor once
var next_grab := 0.0             ## not before, in seconds of play
var mad := false                      ## this lunge can't be stopped with a light blow
var next_lunge := 0.0
var next_charge := 0.0
var heard := Vector3.ZERO        ## what it went to look at, how loud that was, and how long it has stood there
var loud := 0.0
var stood := -1.0                ## below zero: still on the way
# Everybody else:
var to := Vector3.ZERO
var to_yaw := 0.0
var _tick := 0
var _side := 1.0
var _still := 0.0                ## a blow that goes in stops both for a blink
var _last := Vector3.ZERO
var _moan := randf_range(3.0, 12.0)
var _glow: OmniLight3D


func setup(p_id: int, p_kind: int, p_look: int, at: Vector3) -> void:
	id = p_id
	kind = p_kind
	look = p_look
	hp = STATS[kind][0]
	position = at
	to = at
	_last = at
	body.setup(People.dead(KINDS[kind], look), true, fposmod(look * 0.37 + 0.1, 1.0))
	add_child(body)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if kind == 4:
		body.scale = Vector3.ONE * 1.22
	if kind == 4 and DisplayServer.get_name() != "headless":
		_glow = Build.lamp_light(self, Vector3(0, 1.9, -0.4), Color(0.5, 0.95, 1.0), 1.0, 5.0)


static func keys_state(s: int) -> String:
	return ["IDLE", "WANDER", "LOOK", "CHASE", "WINDUP", "RECOVER", "STAGGER", "STILL", "DOWN", "SLEEP", "FEED", "RISE", "GRAB", "GRIP", "CHARGE", "FLOOR"][s]


func is_up() -> bool:
	return state != DOWN and state != FLOOR


## Holds its arms up in front of it: light blows from the front do next to nothing.
func guards() -> bool:
	return kind == 2 and state in [CHASE, RECOVER]


## Can still be put down quietly: it knows nothing, or has only this moment noticed.
func open_to_quiet(late := 0.45) -> bool:
	return kind != 4 and (state in [IDLE, WANDER, LOOK, STILL, SLEEP, FEED, RISE] or state == CHASE and since < late)


func set_state(s: int) -> void:
	if s == state:
		return
	state = s
	since = 0.0
	struck = false
	match s:
		CHASE:
			if body.reach < 0.1:
				Sound.at("zombie_alert", position + Vector3(0, 1.6, 0), 0.0 if kind != 4 else 6.0, 6.0, _voice())
		WINDUP:
			Sound.at("zombie_attack", position + Vector3(0, 1.6, 0), 0.0, 5.0, _voice())
		RISE:
			Sound.at("zombie_groan_3", position + Vector3(0, 0.5, 0), -2.0, 6.0, _voice() * 0.8)
			Sound.at("corn_rustle", position, -4.0, 5.0)
		GRAB:
			Sound.at("zombie_attack", position + Vector3(0, 1.6, 0), 1.0, 6.0, _voice() * 0.68)
		GRIP:
			Sound.at("feeding", position + Vector3(0, 1.4, 0), 0.0, 6.0)
		CHARGE:
			Sound.at("zombie_alert", position + Vector3(0, 1.6, 0), 5.0, 10.0, 0.62)
		FLOOR:
			Sound.at("zombie_death", position + Vector3(0, 0.5, 0), -5.0, 5.0, _voice() * 1.15)
		DOWN:
			Sound.at("zombie_death", position + Vector3(0, 1.0, 0), -2.0, 5.0, _voice())


func _voice() -> float:
	return [1.0, 1.05, 1.25, 0.85, 0.55][kind] + (look % 5 - 2) * 0.04


func windup() -> float:
	return STATS[kind][5] * (0.72 if mad else 1.0)


func hit(way_: Vector3, hard: bool) -> void:
	body.flash()
	_side = -_side
	body.jolt = _side * (1.0 if hard else 0.75)
	_still = 0.07 if hard else 0.045
	Fx.blood(get_parent(), position + Vector3(0, 1.35, 0), way_ + Vector3.UP * 0.4)
	Sound.at("impact_flesh", position + Vector3(0, 1.3, 0), 0.0 if hard else -3.0, 5.0)


func show_frame(delta: float, eye: Vector3, seen: bool) -> void:
	since += delta
	if Net.guest:
		position = position.lerp(to, 1.0 - exp(-13.0 * delta))
		rotation.y = lerp_angle(rotation.y, to_yaw, 1.0 - exp(-12.0 * delta))
	var d := position.distance_to(eye)
	_tick += 1
	var every := 1 if d < 14.0 and seen else 2 if d < 24.0 and seen else 4 if seen else 12
	if (_tick + id) % every != 0:
		return
	_still -= delta
	if _still > 0.0 and state != DOWN:
		return
	var dt := delta * every
	var moved := position - _last
	_last = position
	var v := moved / maxf(dt, 0.001)
	if v.length() > 9.0:
		v = Vector3.ZERO
	body.velocity = body.velocity.lerp(basis.inverse() * v, 0.5)
	body.reach = Body._damp(body.reach, 1.0 if state in [CHASE, WINDUP, GRIP] or state == CHARGE and since > ROAR else 0.0, 5.0, dt)
	body.grab = Body._damp(body.grab, 1.0 if state == GRAB and since < GRAB_TIME * 0.85 or state == CHARGE and since < ROAR else 0.0, 11.0, dt)
	body.guard = Body._damp(body.guard, 1.0 if guards() else 0.0, 9.0, dt)
	var strike := windup()
	body.lunge = Body._damp(body.lunge, sin(clampf(since / strike, 0.0, 1.0) * PI) if state == WINDUP else 0.75 + sin(since * 17.0) * 0.25 if state == GRIP else 0.5 if state == CHARGE and since > ROAR else 0.0, 14.0, dt)
	body.stagger = Body._damp(body.stagger, (1.0 if since < 0.35 else 0.6) if state == STAGGER else 0.0, 12.0, dt)
	match state:
		DOWN:
			body.fall = minf(body.fall + dt * 2.6, 1.0)
		SLEEP:
			body.fall = minf(body.fall + dt * 1.1, 1.0)
		FLOOR:                                     # twitches, and more so when it's about to get up
			body.fall = minf(body.fall + dt * 2.6, 1.0) - (absf(sin(since * 9.0)) * 0.1 if since > FLOORED - 1.4 else 0.0)
		RISE:
			body.fall = 1.0 - smoothstep(0.15, 0.95, since / RISING)
		_:
			body.fall = maxf(body.fall - dt * 3.5, 0.0)
	body.crouch = Body._damp(body.crouch, 1.25 if state == FEED else 0.0, 6.0, dt)
	if state == FEED:
		body.lunge = 0.45 + sin(since * 5.0 + id) * 0.18
	body.animate(dt)
	if state == SLEEP:                             # one can hear them breathe, if one listens
		_moan -= dt
		if _moan <= 0.0 and d < 9.0:
			_moan = randf_range(3.2, 4.6)
			Sound.at("zombie_groan_%d" % (id % 2 + 2), position + Vector3(0, 0.3, 0), -17.0, 2.5, 0.5, 0.02)
		return
	if state == FEED:
		_moan -= dt
		if _moan <= 0.0 and d < 26.0:
			_moan = randf_range(1.7, 2.6)
			Sound.at("feeding", position + Vector3(0, 0.5, 0), -5.0, 4.5)
		return
	if state == FLOOR:
		return
	if state == DOWN:
		if since > 7.0:
			position.y = -(since - 7.0) * 0.25
		return
	_moan -= dt
	if _moan <= 0.0 and d < 26.0:
		_moan = randf_range(5.0, 14.0) if state != CHASE else randf_range(2.5, 5.0)
		if kind != 2:
			Sound.at("zombie_groan_%d" % (randi() % 4 + 1), position + Vector3(0, 1.6, 0), -6.0 if state != CHASE else -2.0, 5.0, _voice())
