## A barrel smoker full of ribs. Zombies from all over come for it, stand in the coals, and when
## the time is up it has burned down, or goes off if somebody saw to that.
class_name Smoker
extends Node3D

const LURE := 38.0
const LURE_EVERY := 0.6
const BLAST := 320.0
const BLAST_RADIUS := 7.0
const SIZZLE := preload("res://assets/audio/generated/gas_burst.wav")

static var _mesh: Mesh

var fire: ThrownData
var blast := BLAST

var _left := 0.0
var _pulse := 0.0
var _ghost := Net.ghost               # a friend's, for show


func _ready() -> void:
	_left = fire.burn_time
	var body := MeshInstance3D.new()
	body.mesh = _shape()
	add_child(body)
	var smoke := Fx.make_cloud([Color(0.5, 0.48, 0.45, 0.35), 26, 0.7, 1.7], 3.2, 9.0)
	smoke.one_shot = false
	smoke.explosiveness = 0.0
	(smoke.process_material as ParticleProcessMaterial).gravity = Vector3(0.3, 1.1, 0.1)
	smoke.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 12, 8))
	smoke.position = Vector3(0.62, 1.85, 0)
	smoke.emitting = true
	add_child(smoke)
	FirePool.light(get_parent(), global_position + Vector3.UP * 0.3, fire)
	AudioManager.play_3d(SIZZLE, global_position, 2.0, 0.05, 12.0, 70.0)


func _physics_process(delta: float) -> void:
	Net.as_ghost(_ghost, global_position, _live.bind(delta))


func _live(delta: float) -> void:
	_left -= delta
	_pulse -= delta
	if _pulse <= 0.0:
		_pulse = LURE_EVERY
		for z in (get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
			if z.global_position.distance_to(global_position) < LURE:
				z.lure(global_position, LURE_EVERY * 2.5)
	if _left <= 0.0:
		if blast > 0.0:
			Blast.explode(self, global_position + Vector3.UP * 0.5, BLAST_RADIUS, blast)
		queue_free()


static func _shape() -> Mesh:
	if _mesh == null:
		var k := MeshKit.new()
		var iron := Color(0.035, 0.035, 0.04)
		var steel := Color(0.4, 0.4, 0.42)
		var drum: Array[Vector2] = [Vector2(0, -0.62), Vector2(0.34, -0.62), Vector2(0.36, -0.58), Vector2(0.36, 0.58), Vector2(0.34, 0.62), Vector2(0, 0.62)]
		k.lathe(drum, MeshKit.place(Vector3(0, 0.95, 0), Vector3(0, 0, PI * 0.5)), iron, 0.5, 0.55, 18)
		for x: float in [-0.45, 0.45]:
			for z: float in [-0.26, 0.26]:
				k.rod(Vector3(x, 0.72, z * 0.7), Vector3(x * 1.1, 0.0, z * 1.2), 0.025, iron, 0.6, 0.5, 8)
		k.rod(Vector3(0.62, 1.05, 0), Vector3(0.62, 1.8, 0), 0.06, iron, 0.6, 0.5, 12)
		k.rod(Vector3(-0.3, 1.18, 0.33), Vector3(0.3, 1.18, 0.33), 0.018, steel, 0.8, 0.35, 8)
		k.block(Vector3(1.0, 0.03, 0.26), MeshKit.place(Vector3(0, 0.88, 0.47)), Color(0.3, 0.17, 0.08), 0.0, 0.8, 0.01)
		for i in 3:
			k.block(Vector3(0.24, 0.05, 0.14), MeshKit.place(Vector3(-0.3 + i * 0.3, 0.92, 0.47), Vector3(0, 0.2 * i, 0)), Color(0.28, 0.07, 0.03), 0.1, 0.45, 0.02)
		_mesh = k.commit()
	return _mesh
