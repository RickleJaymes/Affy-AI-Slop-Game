## What the player's character says without being asked: about the dark, a bite, an empty gun or
## nothing at all. Never talks over the radio, and never twice in a row about the same thing.
class_name Banter
extends Node

const REST := 20.0                    ## seconds between two remarks
const SWARM := 7                     ## of them close by are worth a word
const LOOK_EVERY := 1.5               ## seconds between two looks around
const QUIET := Vector2(150.0, 260.0)   ## this long without a word and without trouble

## Occasion -> [chance, seconds before it may come up again, how long the remark may wait for its turn]
const OCCASIONS := {
	&"start": [1.0, 0.0, 30.0], &"quiet_kill": [0.45, 50.0, 3.0], &"loud": [1.0, 60.0, 3.0], &"bitten": [1.0, 60.0, 6.0], &"broke": [0.9, 40.0, 3.0],
	&"shelter": [1.0, 0.0, 12.0], &"empty": [0.9, 40.0, 2.0], &"hurt": [0.4, 28.0, 1.5], &"low": [1.0, 45.0, 3.0], &"night": [1.0, 0.0, 25.0],
	&"dawn": [1.0, 0.0, 25.0], &"gun": [0.75, 50.0, 4.0], &"special": [0.85, 20.0, 4.0], &"foreman": [1.0, 0.0, 20.0],
	&"idle": [1.0, 0.0, 5.0], &"heal": [0.4, 70.0, 2.0], &"build": [0.4, 90.0, 3.0], &"level": [0.7, 90.0, 8.0], &"self": [1.0, 0.0, 8.0],
	&"throw": [0.55, 30.0, 1.0], &"swarm": [1.0, 75.0, 3.0], &"loot": [0.12, 120.0, 2.0], &"music": [1.0, 150.0, 6.0], &"hungry": [0.8, 240.0, 8.0],
	&"joined": [1.0, 20.0, 15.0], &"friend_down": [1.0, 25.0, 4.0], &"saved": [1.0, 20.0, 6.0],
	&"car": [0.7, 70.0, 3.0], &"roadkill": [0.35, 28.0, 1.2], &"wreck": [1.0, 20.0, 5.0],
}

var radio: Radio
## Remarks made so far, for tests.
var said: Array[StringName] = []

var _player: Player
var _manager: ZombieManager
var _voice := AudioStreamPlayer.new()
var _shelf := VoiceShelf.new()
var _known := {}                       # whose lines were sent for
var _wish: StringName                  # what is waiting to be said
var _wish_left := 0.0
var _wish_delay := 0.0
var _rest := 0.0
var _ready_at := {}                    # occasion -> time it may come up again
var _bags := {}                        # occasion -> lines not said yet
var _time := 0.0
var _quiet := 90.0
var _level := 1
var _weak := false
var _look := 0.0
var _friends := 0                      # who were there when it last looked
var _fallen := 0
var _music := false
var _was_down := false
var _bitten := false


static func create(p_radio: Radio) -> Banter:
	var b := Banter.new()
	b.name = "Banter"
	b.radio = p_radio
	return b


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	_voice.bus = AudioManager.EFFECTS
	_voice.volume_db = -1.0
	add_child(_voice)
	add_child(_shelf)
	Events.run_started.connect(wish.bind(&"start", 3.0))
	Events.night_started.connect(func(_night: int) -> void: wish(&"night", 7.0))
	Events.day_started.connect(func(_day: int) -> void: wish(&"dawn", 8.0))
	Events.quiet_kill.connect(wish.bind(&"quiet_kill", 1.0))
	Events.pack_called.connect(wish.bind(&"loud", 0.3))
	Events.weapon_broke.connect(wish.bind(&"broke", 0.5))
	Events.slept.connect(wish.bind(&"shelter", 7.0))
	(func() -> void: _player.wounds.changed.connect(_on_wound)).call_deferred()
	Events.special_met.connect(func(_z: ZombieData) -> void: wish(&"special", 0.5))
	Events.boss_appeared.connect(func(_z: Zombie) -> void: wish(&"foreman", 5.0))
	Events.player_damaged.connect(func(info: DamageInfo) -> void:
		if info.amount >= 6.0:
			wish(&"hurt"))
	Events.player_health_changed.connect(_on_health)
	Events.ammo_changed.connect(func(mag: int, reserve: int) -> void:
		var w := _player.weapons.current
		if mag == 0 and reserve == 0 and w and w.mag_size > 0:
			wish(&"empty", 0.3))
	Events.item_gained.connect(func(item: ItemData, _count: int) -> void:
		if item.is_weapon() and _time > 5.0:
			wish(&"gun", 0.6))
	Events.structure_built.connect(func(_s: Structure) -> void: wish(&"build", 0.4))
	Events.run_over.connect(func(_z: ZombieData) -> void: wish(&"roadkill", 0.2))
	Events.car_burning.connect(func(car: Vehicle) -> void:
		if car.gap_to(_player.global_position) < 6.0:
			wish(&"wreck", 0.6))
	for car: Vehicle in get_tree().get_nodes_in_group("vehicle"):
		car.driver_changed.connect(func() -> void:
			if car.driver:
				wish(&"car", 1.6))
	Events.container_searched.connect(wish.bind(&"loot", 1.0))
	_player.item_use.thrown.connect(func(_item: StringName, _from: Vector3, _speed: Vector3) -> void: wish(&"throw", 0.1))
	Events.player_died.connect(hush)
	_player.role.changed.connect(func() -> void:
		_fetch_lines(_player)
		if _player.role.level > _level and _time > 5.0:
			wish(&"level", 1.0)
		_level = _player.role.level)


## Asks for a remark. It is made as soon as nobody else is talking, or not at all.
func wish(occasion: StringName, delay := 0.0) -> void:
	var o: Array = OCCASIONS[occasion]
	if _time < _ready_at.get(occasion, 0.0) or randf() > o[0]:
		return
	if _wish != &"" and OCCASIONS[_wish][2] > o[2]:
		return                         # something that can't be put off as easily is waiting
	_wish = occasion
	_wish_delay = delay + (randf() * 3.0 if Net.active and OCCASIONS[occasion][2] > 5.0 else 0.0)       # not all at once
	_wish_left = _wish_delay + o[2]


func hush() -> void:
	_wish = &""
	_voice.stop()


func is_talking() -> bool:
	return _voice.playing


func _physics_process(delta: float) -> void:
	if not GameState.running or _player.role.data == null:
		return
	_time += delta
	_rest -= delta
	_quiet -= delta
	_look -= delta
	if _look <= 0.0:
		_look = LOOK_EVERY
		_look_around()
	if radio.is_talking() or (_quiet < 6.0 and _near(22.0)):
		_quiet = maxf(_quiet, 25.0)
	if _quiet <= 0.0:
		_quiet = randf_range(QUIET.x, QUIET.y)
		wish(&"idle")
	if _wish == &"":
		return
	_wish_delay -= delta
	_wish_left -= delta
	if _wish_left <= 0.0:
		_wish = &""
	elif _wish_delay <= 0.0 and _rest <= 0.0 and not radio.is_talking() and not _voice.playing and not Net.crew.is_talking():
		say(_wish)
		_wish = &""


func _fetch_lines(who: Player) -> void:
	if who.role.data and not _known.has(who.role.data.id):
		_known[who.role.data.id] = true
		_shelf.fetch(who.role.data.looks.words)


## Things nobody announces: friends, music, a crowd, an empty stomach.
func _look_around() -> void:
	var mates := get_tree().get_nodes_in_group("teammate")
	var fallen := mates.filter(func(m: Teammate) -> bool: return m.downed and m.global_position.distance_to(_player.global_position) < 40.0).size()
	if mates.size() > _friends:
		wish(&"joined", 2.5)
		mates.map(_fetch_lines)
	if fallen > _fallen:
		wish(&"friend_down", 0.4)
	_friends = mates.size()
	_fallen = fallen
	var line := Net.crew.lifeline
	var down := is_instance_valid(line) and line.is_down()
	if _was_down and not down:
		wish(&"saved", 1.0)
	_was_down = down
	var music := get_tree().get_nodes_in_group(Jukebox.GROUP).any(func(j: Jukebox) -> bool: return j.is_playing())
	if music and not _music:
		wish(&"music", 2.0)
	_music = music
	if _manager.alive_zombies().filter(func(z: Zombie) -> bool: return not z.is_unaware() and z.global_position.distance_to(_player.global_position) < 20.0).size() >= SWARM:
		wish(&"swarm")
	if minf(_player.needs.food, _player.needs.water) < 25.0:
		wish(&"hungry", 1.0)


func say(occasion: StringName) -> void:
	_ready_at[occasion] = _time + OCCASIONS[occasion][1]
	if not Settings.get_value("comments"):
		return
	var line := _draw(occasion)
	if line == "":
		return
	var words := _player.role.data.looks.words
	var clip := words.clip(line)
	var length := 1.8 + line.length() * 0.045
	if clip:
		_voice.stream = clip
		_voice.play()
		length = clip.get_length()
	else:
		AudioManager.play_2d(Radio.PEN, -14.0, 0.1)
	_rest = length + REST
	_quiet = randf_range(QUIET.x, QUIET.y)
	said.append(occasion)
	Events.spoken.emit(_player.role.data.display_name, line, length + 0.4)
	Net.crew.said(line)


## Goes through all lines of an occasion before one comes back.
func _draw(occasion: StringName) -> String:
	var bag: Array = _bags.get(occasion, [])
	if bag.is_empty():
		bag = (_player.role.data.looks.words.lines.get(occasion, []) as Array).duplicate()
		bag.shuffle()
		_bags[occasion] = bag
	return bag.pop_back() if not bag.is_empty() else ""


func _near(reach: float) -> bool:
	return _manager.alive_zombies().any(func(z: Zombie) -> bool: return z.global_position.distance_to(_player.global_position) < reach)


func _on_wound() -> void:
	if _player.wounds.infection > 0.0 and not _bitten:
		wish(&"bitten", 0.8)
	_bitten = _player.wounds.infection > 0.0


func _on_health(now: float, most: float) -> void:
	if now > most * 0.5:
		_weak = false
	elif now > 0.0 and now < most * 0.25 and not _weak:
		_weak = true
		wish(&"low", 0.4)
