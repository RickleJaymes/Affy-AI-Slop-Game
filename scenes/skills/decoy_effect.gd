## Noisemaker: a thrown gadget that zombies chase instead of the player.
extends SkillEffect

const BEEP := preload("res://assets/audio/generated/decoy_beep.wav")
const LURE_EVERY := 0.6
const BLAST_RADIUS := 5.0


func start(player: Player, skill: SkillData) -> bool:
	var from := throw_from(player, 16.0)
	var reach := player.role.reach(skill)
	var damage := player.role.power(skill) if player.role.bonus(&"decoy_blast") > 0.0 else 0.0
	var gadget := Throwable.launch(player.get_parent(), _gadget(), from[0], from[1], player.role.duration(skill))
	gadget.pulse_every = LURE_EVERY
	gadget.pulsed.connect(func() -> void:
		_call(gadget)
		for z in (gadget.get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
			if z.global_position.distance_to(gadget.global_position) <= reach:
				z.lure(gadget.global_position, LURE_EVERY * 2.5))
	gadget.expired.connect(func() -> void:
		if damage > 0.0:
			Blast.explode(gadget, gadget.global_position, BLAST_RADIUS, damage))
	_dress(gadget)
	return true


func _gadget() -> Mesh:
	return Throwable.decoy_mesh()


func _dress(_thing: Throwable) -> void:
	pass


func _call(gadget: Throwable) -> void:
	AudioManager.play_3d(BEEP, gadget.global_position, 2.0, 0.03, 10.0, 60.0)
