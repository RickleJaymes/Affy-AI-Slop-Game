## Root Access: whoever Lapper looks at works for him now, until they crash.
extends SkillEffect

const DEAD_EYE := preload("res://scenes/skills/dead_eye_effect.gd")
const SOUND := preload("res://assets/audio/generated/hack.wav")
const BODIES := 2
const BLAST := 1.8            ## times its blows, when it crashes


func start(player: Player, skill: SkillData) -> bool:
	var ahead: Vector3 = player.camera_rig.get_aim_ray().direction
	var from := player.get_shoulder_position()
	var picked: Array[Zombie] = DEAD_EYE.in_view(player, player.role.reach(skill)).filter(func(z: Zombie) -> bool: return not z.data.boss and not z.is_hacked())
	var off := func(z: Zombie) -> float: return ahead.angle_to(z.global_position + Vector3.UP - from) + z.global_position.distance_to(from) * 0.012
	picked.sort_custom(func(a: Zombie, b: Zombie) -> bool: return off.call(a) < off.call(b))
	picked = picked.slice(0, BODIES + player.role.extra(skill))
	if picked.is_empty() and not Net.ghost:
		Events.notice.emit("Nobody in sight to hack", Events.NOTICE_WARN)
		return false
	var power := player.role.power(skill)
	for z in picked:
		z.note_hitter(Net.my_id())
		z.hack(player.role.duration(skill), power, power * BLAST)
		SkillFx.spark(player.get_parent(), from + ahead * 0.4, z.global_position + Vector3.UP * 1.3 * z.data.height_scale)
	AudioManager.play_2d(SOUND, -2.0, 0.03)
	player.model.kick(0.6)
	return true
