## Bait Bunny: a rabbit that runs out, sits down and thumps. Everything dead wants to hold it, and
## what it leaves behind when it hops off is not chocolate.
extends "res://scenes/skills/decoy_effect.gd"

const THUMP := preload("res://assets/audio/generated/step_wood_2.wav")


func _goes_off(_player: Player) -> bool:
	return true


func _gadget() -> Mesh:
	return Bunny.MODELS[0]


func _dress(thing: Throwable) -> void:
	thing.scale = Vector3.ONE * 1.35
	thing.dress(Bunny.MATERIAL, Vector3(0, -0.05, 0), Basis.IDENTITY)
	thing.landed.connect(func(_at: Vector3, _n: Vector3) -> void: thing.stand_up())


func _call(thing: Throwable) -> void:
	AudioManager.play_3d(THUMP, thing.global_position, 6.0, 0.05, 12.0, 60.0)
	var hop := thing.create_tween()
	hop.tween_property(thing.body(), "position:y", 0.22, 0.13).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	hop.tween_property(thing.body(), "position:y", 0.0, 0.13).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
