## Only Child Rage: getting hurt fills the meter, killing tops it up. When it is full he snaps, and
## for a while everything in front of him has a problem.
extends RoleHabit

const SOUND := preload("res://assets/audio/generated/skill_surge.wav")
const HURT_TO_SNAP := 65.0       ## health lost
const PER_KILL := 0.022
const COOL_AFTER := 9.0          ## seconds without a fight
const SECONDS := 10.0
const RED := Color(1.0, 0.16, 0.08)

var anger := 0.0
var raging := false

var _calm := 0.0
var _player: Player


func start(player: Player) -> void:
	_player = player
	modifiers = {&"gun_damage": 0.5, &"melee_damage": 0.5, &"fire_rate": 0.25, &"reload_speed": 0.35, &"damage_taken": -0.3, &"recoil": -0.3}
	player.health.damaged.connect(_on_hurt)
	Events.zombie_killed.connect(_on_kill)


func stop(player: Player) -> void:
	player.health.damaged.disconnect(_on_hurt)
	Events.zombie_killed.disconnect(_on_kill)


func active() -> bool:
	return raging


func ratio() -> float:
	return anger


func title() -> String:
	return "ONLY CHILD RAGE!" if raging else "RAGE"


func provoke(amount: float) -> void:
	_calm = 0.0
	if raging or _player.health.is_dead():
		return
	anger = minf(anger + amount * _player.role.mult(&"rage_gain"), 1.0)
	if anger >= 1.0:
		_snap()


func tick(player: Player, delta: float) -> void:
	if raging:
		anger -= delta / (SECONDS * player.role.mult(&"rage_time"))
		if anger <= 0.0:
			_cool_down()
		return
	_calm += delta
	if _calm > COOL_AFTER:
		anger = maxf(anger - delta * 0.03, 0.0)


func _snap() -> void:
	raging = true
	_player.role.refresh()
	AudioManager.play_2d(SOUND, 0.0, 0.0)
	SkillFx.ring(_player.get_parent(), _player.global_position + Vector3.UP * 0.12, 5.0, RED, 0.5)
	_player.camera_rig.add_recoil(deg_to_rad(1.6), deg_to_rad(randf_range(-1.0, 1.0)), 1.0)
	for z in (_player.get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
		if z.global_position.distance_to(_player.global_position) < 4.0 and not z.data.boss:
			z.stagger()
	Events.notice.emit("ONLY CHILD RAGE!", RED)


func _cool_down() -> void:
	raging = false
	anger = 0.0
	var blast := _player.role.bonus(&"rage_blast")
	_player.role.refresh()
	if blast > 0.0:                      # rage quit: the controller goes flying
		Blast.explode(_player, _player.global_position + Vector3.UP * 0.4, 6.0, blast)


func _on_hurt(info: DamageInfo) -> void:
	provoke(info.amount * _player.health.damage_scale / HURT_TO_SNAP)


func _on_kill(_z: ZombieData, _headshot: bool, _pos: Vector3) -> void:
	if Net.others_kill:
		return
	provoke(PER_KILL)
