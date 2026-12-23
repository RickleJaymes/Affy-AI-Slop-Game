## Hot Potato: straight out of the coals, with something extra in it.
extends "res://scenes/skills/frag_effect.gd"

static var _spud: Mesh


func _shape() -> Mesh:
	if _spud == null:
		var k := MeshKit.new()
		var foil := Color(0.5, 0.5, 0.52)
		k.lathe([Vector2(0, -0.08), Vector2(0.034, -0.068), Vector2(0.052, -0.03), Vector2(0.056, 0.01), Vector2(0.046, 0.05), Vector2(0.026, 0.074), Vector2(0, 0.08)], MeshKit.place(Vector3.ZERO, Vector3(PI * 0.5, 0, 0)), foil, 0.85, 0.35, 12)
		k.block(Vector3(0.05, 0.03, 0.1), MeshKit.place(Vector3(0, 0.038, 0)), Color(0.75, 0.55, 0.2), 0.0, 0.8, 0.012)
		k.rod(Vector3(0, 0.05, 0), Vector3(0.015, 0.11, 0.01), 0.005, Color(0.7, 0.12, 0.05), 0.0, 0.8, 6)
		_spud = k.commit()
	return _spud
