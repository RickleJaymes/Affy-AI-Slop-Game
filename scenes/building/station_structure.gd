## Somewhere to make things: a campfire, a workbench, a gunsmith's bench. Whoever stands close by can
## make what needs it (see Crafter.stations).
class_name StationStructure
extends Structure

const GROUP := "station"
const REACH := 3.6
const FIRE_NOISE := 14.0            ## a fire is seen: as far as they come to look at it
const LEVELS := {&"campfire": 1, &"workbench": 2, &"toolbench": 3}

var _light: OmniLight3D
var _time := 0.0


func _ready() -> void:
	super()
	mark(self, LEVELS[data.id])
	if data.id != &"campfire":
		return
	collision_layer = Layers.TRAP
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.55, 0.22)
	_light.light_energy = 2.2
	_light.omni_range = 8.0
	_light.position.y = 0.7
	_light.light_specular = 0.1
	_light.add_to_group(Exposure.LAMPS)
	add_child(_light)
	var flame := SkillFx.flames(0.28, 16, 0.6)
	flame.position.y = 0.08
	add_child(flame)


## Anything can be a station, also the benches that come with a shelter.
static func mark(node: Node3D, level: int) -> void:
	node.add_to_group(GROUP)
	node.set_meta(&"station", level)


func _process(delta: float) -> void:
	if _light:
		_time += delta
		_light.light_energy = 2.0 + 0.35 * sin(_time * 11.0) + 0.25 * sin(_time * 17.3)


func _physics_process(_delta: float) -> void:
	if _light and not Net.guest and Engine.get_physics_frames() % 600 == 0:
		Events.noise_emitted.emit(global_position, FIRE_NOISE, self)
