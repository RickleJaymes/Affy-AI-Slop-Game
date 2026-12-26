## Controller Toss: it always gets thrown. It clatters into a corner, and the dead go and see who is there.
extends "res://scenes/skills/decoy_effect.gd"

const CLACK := preload("res://assets/audio/generated/step_wood_2.wav")

static var _pad: Mesh


func _call(gadget: Throwable) -> void:
	AudioManager.play_3d(CLACK, gadget.global_position, -2.0, 0.2, 7.0, 30.0)


func _gadget() -> Mesh:
	if _pad == null:
		var k := MeshKit.new()
		var black := Color(0.035, 0.035, 0.04)
		k.block(Vector3(0.15, 0.036, 0.08), MeshKit.place(Vector3.ZERO), black, 0.0, 0.5, 0.014)
		for s: float in [-1.0, 1.0]:
			k.rod(Vector3(s * 0.07, 0, 0.005), Vector3(s * 0.088, -0.012, 0.085), 0.023, black, 0.0, 0.5, 12)
			k.rod(Vector3(s * 0.034, 0.01, 0.02), Vector3(s * 0.034, 0.033, 0.02), 0.012, black * 1.8, 0.0, 0.7, 10)
		var colors: Array[Color] = [Color(0.6, 0.06, 0.04), Color(0.06, 0.4, 0.1), Color(0.06, 0.14, 0.55), Color(0.6, 0.42, 0.04)]
		for i in 4:
			var at := Vector3(0.052, 0.014, -0.012) + Vector3(0.013, 0, 0).rotated(Vector3.UP, i * PI * 0.5)
			k.rod(at, at + Vector3(0, 0.009, 0), 0.0055, colors[i], 0.0, 0.3, 8)
		k.rod(Vector3(0, 0, -0.04), Vector3(0.02, 0.01, -0.17), 0.004, black, 0.0, 0.6, 6)       # what is left of the cable
		_pad = k.commit()
	return _pad
