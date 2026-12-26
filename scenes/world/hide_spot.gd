## Something big enough to get into: a wardrobe, a dumpster. Nobody finds who is in there, unless one of the dead
## watched them climb in; then it reaches in after them. The town map says where they are (group "hide_spot").
class_name HideSpot
extends Interactable

const IN := 0.6                       ## seconds before one can get out again
const SAW_IT := 1.2                   ## seconds since one of them last saw the player that count as watching
const FOUND := 1.8                    ## metres from which it reaches in
const SOUND := preload("res://assets/audio/generated/container_open.wav")

var inside: Player                    ## the player of this computer, or null
var eyes := 0.95                      ## height one looks out from
var known := false                    ## somebody saw them get in

var _time := 0.0


## `at` is the floor in front of it, -Z the way one looks out.
static func make(parent: Node, at: Transform3D, what: String) -> HideSpot:
	var spot := create(Vector3(1.1, 1.5, 1.0), Vector3(0, 0.9, 0.35), "Hide in the %s" % what) as Interactable
	spot.set_script(HideSpot)
	var hide := spot as HideSpot
	hide.prompt = "Hide in the %s" % what
	hide.hold_time = 0.25
	hide.around_solid = true
	parent.add_child(hide)
	hide.global_transform = at * Transform3D(Basis.IDENTITY, Vector3(0, 0.9, 0.35))
	hide.interacted.connect(hide.enter)
	return hide


func _ready() -> void:
	set_physics_process(false)


func _floor() -> Vector3:
	return global_transform * Vector3(0, -0.85, -0.35)


func enter(p: Player) -> void:
	if p.hidden_in or inside:
		return
	inside = p
	_time = 0.0
	known = _zombies().any(func(z: Zombie) -> bool:
		return not z.is_unaware() and z.lost_time < SAW_IT and z.global_position.distance_to(p.global_position) < 20.0)
	p.hidden_in = self
	p.is_aiming = false
	p.crouching = true
	p.weapons.interrupt()
	p.flashlight.set_on(false)
	p.velocity = Vector3.ZERO
	p.model_hidden = true
	p.camera_rig.yaw = global_rotation.y
	p.camera_rig.pitch = 0.0
	AudioManager.play_3d(SOUND, global_position, -12.0, 0.1, 3.0, 12.0)
	set_physics_process(true)


func leave() -> void:
	set_physics_process(false)
	if is_instance_valid(inside):
		inside.hidden_in = null
		inside.model_hidden = false
		AudioManager.play_3d(SOUND, global_position, -12.0, 0.1, 3.0, 12.0)
	inside = null


func _zombies() -> Array[Zombie]:
	return (get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(inside) or inside.health.is_dead():
		leave()
		return
	_time += delta
	inside.velocity = Vector3.ZERO
	inside.global_position = _floor()
	if known:
		for z in _zombies():
			if not z.is_unaware() and z.global_position.distance_to(inside.global_position) < FOUND:
				var p := inside
				leave()
				p.struggle.grab(z)
				return
	if _time > IN and inside.can_look() and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump")):
		leave()
