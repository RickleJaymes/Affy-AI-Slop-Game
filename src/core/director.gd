## Watches how it's going and decides what comes next: quiet, dread, chaos, and quiet again. Only the host has one.
## `stress` is how hard it has been lately, 0 to 1. After a peak nobody new comes and nothing happens for a while.
class_name Director
extends Node

const PEAK := 0.8
const REST := 42.0
const SLIP_FIRST := 170.0
const SLIP_AGAIN := [235.0, 330.0]
const SLIP_LONG := 48.0

var world: World
var stress := 0.0
var rest := 0.0
var quiet := 0.0                 ## seconds since anything happened at all
var log: Array[String] = []      ## what it did, for the tests
var _was := {}                   ## peer -> health a moment ago
var _event := 45.0
var _slip := SLIP_FIRST
var _slip_left := -1.0
var _last := ""
var _tick := 0.0
var _rng := RandomNumberGenerator.new()


func setup(w: World) -> void:
	world = w
	_rng.randomize()


func resting() -> bool:
	return rest > 0.0


## How many there may be, as a share of the usual: fewer when they struggle, a few more when it's too easy.
func crowd() -> float:
	return lerpf(1.1, 0.65, stress)


## Somebody is badly hurt and nobody has anything against it.
func mercy() -> bool:
	return world.people().any(func(p: Dictionary) -> bool: return p.state == Player.UP and p.hp < 0.45)


func _process(delta: float) -> void:
	if Net.guest or world.over or world.horde == null or world.horde.frozen:
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.25
		_feel(0.25)
	rest = maxf(rest - delta, 0.0)
	_slips(delta)
	if rest > 0.0 or world.st.night or world.st.hour or world.st.clock < 20.0:
		return
	quiet += delta
	_event -= delta * (1.0 if stress < 0.45 else 0.35)
	if _event <= 0.0:
		_event = _rng.randf_range(42.0, 80.0)
		_something()


func _feel(dt: float) -> void:
	var after := 0
	for d: Dead in world.horde.all.values():
		after += int(d.state in [Dead.CHASE, Dead.WINDUP, Dead.RECOVER, Dead.GRAB, Dead.GRIP, Dead.CHARGE] and not d.penned)
	stress += minf(after, 4) * 0.022 * dt
	for p: Dictionary in world.people():
		var had: float = _was.get(p.id, p.hp)
		if p.hp < had:
			stress += (had - p.hp) * 0.9
		_was[p.id] = p.hp
	if after == 0:
		stress -= 0.016 * dt
	stress = clampf(stress, 0.0, 1.0)
	if stress >= PEAK and rest <= 0.0 and after == 0:          # it's over: let them breathe
		rest = REST
		stress = 0.45
		log.append("rest")


## The hour slips off its hook, or the power fails: dark for under a minute.
func _slips(delta: float) -> void:
	if world.st.hour:
		return
	if world.st.night:
		_slip_left -= delta
		if _slip_left <= 0.0:
			Net.tell("slip", [false])
			_slip = _rng.randf_range(SLIP_AGAIN[0], SLIP_AGAIN[1])
			rest = maxf(rest, 20.0)
		return
	if rest <= 0.0:
		_slip -= delta
	if _slip <= 0.0 and world.local.ready_to_slip():
		slip()


func slip(long := SLIP_LONG) -> void:
	_slip = 9999.0
	_slip_left = long
	log.append("slip")
	Net.tell("omen", [])


func _something() -> void:
	var can := world.local.events()
	if stress > 0.45:
		can = can.filter(func(e: String) -> bool: return e in ["scream", "dark", "train", "stare"])
	can = can.filter(func(e: String) -> bool: return e != _last)
	_last = can[_rng.randi() % can.size()]
	if world.local.happen(_last, _rng):
		log.append(_last)
		quiet = 0.0
