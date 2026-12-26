## A friend from another computer: the same body as the player's own, moved by what arrives over the
## net (see NetCrew). Zombies hunt it like anybody else; what they do to it happens to its owner.
class_name Teammate
extends Player

const CATCH_UP := 15.0               ## how briskly the body follows the last known place
const TOO_FAR := 5.0                 ## metres after which it is put there at once
const EARSHOT := 32.0                ## metres within which one hears what they say
const CALL_OUT := 2.6                ## seconds the name of a skill shows at least
const THROW_SOUND := preload("res://assets/audio/generated/melee_swing.wav")
const BAR := 1.95                    ## height of the name over the feet

var peer := 0
var on_ground := true
var downed := false
var ammo: Array[StringName] = []      ## what the friend's guns take
var bleeding := 0.0                  ## seconds left to help them, 0 = too late or not needed

var _goal := Vector3.ZERO
var _facing := 0.0
var _look := Vector2.ZERO            # yaw, pitch
var _age := 0.0
var _speed := Vector3.ZERO
var _tag := Label3D.new()
var _help: Interactable
var _voice := AudioStreamPlayer3D.new()
var _talks := 0.0
var _doing := ""                      # the skill in use, or what was thrown
var _doing_left := 0.0


static func create(p_peer: int) -> Teammate:
	var t: Node = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	t.set_script(load("res://scenes/player/teammate.gd"))
	t.remove_from_group("player")
	t.name = "Friend%d" % p_peer
	(t.get_node("CameraRig/Pitch/CameraMount/Camera3D") as Camera3D).current = false
	for part: String in ["Stats", "Needs", "Role", "Boons", "Vitals", "Wounds", "Struggle", "Takedown", "Thrower", "ItemUse", "Interactor", "Builder", "Crafter", "Pointer", "Gleaner", "CameraRig"]:
		t.get_node(part).process_mode = PROCESS_MODE_DISABLED
	var mate := t as Teammate
	mate.peer = p_peer
	mate.starting_kit = {}
	return mate


func _ready() -> void:
	super()
	add_to_group("teammate")
	_goal = global_position                  # until its owner tells
	collision_mask = 0
	health.relay = func(info: DamageInfo) -> float: return Net.crew.pass_on_blow(self, info)
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.fixed_size = true
	_tag.pixel_size = 0.0011
	_tag.font_size = 30
	_tag.outline_size = 9
	_tag.position.y = BAR
	_tag.modulate = Color(HudDraw.BONE, 0.85)
	add_child(_tag)
	_voice.bus = AudioManager.EFFECTS
	_voice.unit_size = 9.0
	_voice.volume_db = 3.0
	_voice.max_distance = 60.0
	_voice.position.y = 1.6
	add_child(_voice)
	_help = Interactable.create(Vector3(1.6, 1.0, 1.6), Vector3.UP * 0.45, "")
	_help.interacted.connect(func(_p: Player) -> void: Net.crew.revive(self))
	_help.collision_layer = 0
	add_child(_help)


func has_control() -> bool:
	return false


func can_look() -> bool:
	return false


func grounded() -> bool:
	return on_ground


func shove(speed: Vector3) -> void:
	Net.crew.pass_on_shove(self, speed)


## Dresses it as whoever the friend plays, with their perks, which some buildings and skills ask for.
func become(who: CharacterData, perks: Array, finds: Dictionary) -> void:
	var fresh := role.data != who
	role.data = who
	role.owned.assign(perks)
	boons.owned = finds
	role.refresh()
	if fresh:
		model.dress(who.looks)


## Says a line where it stands. Without a recording there is only the subtitle.
func speak(line: String, clip: AudioStream) -> void:
	var me := Party.me(get_tree())
	if me == null or line == "" or me.global_position.distance_to(global_position) > EARSHOT:
		return
	var length := clip.get_length() if clip else 1.8 + line.length() * 0.045
	if clip:
		_voice.stream = clip
		_voice.play()
	_talks = length
	Events.spoken.emit("%s  (%s)" % [role.data.display_name, Net.name_of(peer)] if Net.name_of(peer) != role.data.display_name else role.data.display_name, line, length + 0.4)


## Shows over the head and in the team list what they are doing.
func call_out(skill: SkillData, lasts: float) -> void:
	_doing = skill.display_name
	_doing_left = maxf(lasts, CALL_OUT)


func threw(item: ItemData) -> void:
	_doing = item.display_name
	_doing_left = CALL_OUT
	model.kick(1.2)
	AudioManager.play_2d(THROW_SOUND, -4.0, 0.1)          # from where they are, see AudioManager


func doing() -> String:
	return _doing if _doing_left > 0.0 and not downed else ""


func is_talking() -> bool:
	return _talks > 0.0


# ---------------------------------------------------------------- news from its owner

## Everything that changes all the time, twenty times a second.
func hear(at: Vector3, speed: Vector3, facing: float, look: Vector2, flags: int, life: float) -> void:
	_goal = at
	_speed = speed
	_facing = facing
	_look = look
	_age = 0.0
	is_sprinting = flags & 1
	is_aiming = flags & 2
	crouching = flags & 4
	on_ground = flags & 8
	on_vehicle = flags & 16
	if bool(flags & 32) != role.hidden:
		role.hidden = flags & 32
		model.set_faded(role.hidden)
	if bool(flags & 64) != flashlight.on:
		flashlight.set_on(flags & 64)
	if flags & 128:
		weapons.combat_timer = 0.3
	health.health = life * health.max_health
	set_downed(flags & 256)


func set_downed(down: bool) -> void:
	if down == downed:
		return
	downed = down
	if down:
		health.health = 0.0
		bleeding = Lifeline.BLEED
		model.die()
	else:
		bleeding = 0.0
		model.stand_up()
	_help.collision_layer = Layers.INTERACTABLE if down else 0


func _physics_process(delta: float) -> void:
	_age += delta
	_talks -= delta
	_doing_left -= delta
	bleeding = maxf(bleeding - delta, 0.0)
	crouch_amount = lerpf(crouch_amount, 1.0 if crouching else 0.0, 1.0 - exp(-crouch_sharpness * delta))
	_capsule.height = lerpf(stand_height, crouch_height, crouch_amount)
	collision.position.y = _capsule.height * 0.5
	if vehicle:
		return                               # the car moves it
	var to := _goal + _speed * minf(_age, 0.25)
	if global_position.distance_to(to) > TOO_FAR:
		global_position = to
		reset_physics_interpolation()
	else:
		global_position = global_position.lerp(to, 1.0 - exp(-CATCH_UP * delta))
	velocity = _speed
	model.rotation.y = lerp_angle(model.rotation.y, _facing, 1.0 - exp(-14.0 * delta))
	aim(lerp_angle(camera_rig.yaw, _look.x, 1.0 - exp(-16.0 * delta)), lerpf(camera_rig.pitch, _look.y, 1.0 - exp(-16.0 * delta)))


## Puts its view, which nobody looks through, where the friend's own is.
func aim(yaw: float, pitch: float) -> void:
	camera_rig.yaw = yaw
	camera_rig.pitch = pitch
	var turn := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	camera_rig.camera.global_transform = Transform3D(turn, global_position + Vector3.UP * lerpf(1.6, 1.05, crouch_amount) + turn * Vector3(0.7, 0.0, 1.6))


## Exactly as it was when the friend did something that depends on it.
func aim_from(view: Transform3D, at: Vector3) -> void:
	_goal = at
	global_position = at
	camera_rig.yaw = view.basis.get_euler().y
	camera_rig.pitch = view.basis.get_euler().x
	camera_rig.camera.global_transform = view


func _process(delta: float) -> void:
	var shown := vehicle == null
	model.visible = shown
	if shown:
		model.animate(delta, self)
	_update_tag()


func _update_tag() -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	var far := eye.global_position.distance_to(global_position)
	_tag.text = Net.name_of(peer) + ("" if far < 25.0 else "\n%d m" % roundi(far))
	if doing() != "":
		_tag.text = "%s\n%s" % [doing().to_upper(), _tag.text]
	if downed:
		_tag.text = "%s\n%s" % [Net.name_of(peer), "DOWN  %d" % ceili(bleeding) if bleeding > 0.0 else "OUT"]
		_help.prompt = "Help %s up" % Net.name_of(peer)
		_help.hold_time = Lifeline.HELP
	_tag.position.y = 1.2 if downed else (2.6 if vehicle else BAR)
	_tag.modulate = Color(HudDraw.RED if downed else Net.color_of(peer), 0.9 if downed else (1.0 if doing() != "" else clampf(far / 6.0, 0.45, 0.95)))


func board(car: Vehicle) -> void:
	vehicle = car
	collision.disabled = true


func unboard(at: Vector3, speed: Vector3) -> void:
	vehicle = null
	collision.disabled = false
	_goal = at
	_speed = speed
	global_position = at
	reset_physics_interpolation()
