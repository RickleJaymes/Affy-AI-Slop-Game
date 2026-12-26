## Data for something the player can build. Instances: resources/structures/.
class_name StructureData
extends Resource

enum Kind { WALL, DOOR, SPIKES, TURRET, GENERATOR, FLOODLIGHT, FENCE, STAIRS, FLOOR, CHEST, FIRE, BENCH, CANS }
enum Look { WOOD_WALL, METAL_WALL, BARRICADE, DOOR, SPIKES, TURRET, GENERATOR, FLOODLIGHT, FENCE, STAIRS, FLOOR, CHEST, FIRE, BENCH, TOOLS, CANS }

@export var id: StringName
@export var display_name := "Structure"
@export var kind := Kind.WALL
@export var look := Look.WOOD_WALL
@export var size := Vector3(2.0, 2.4, 0.2)
@export var max_health := 500.0
@export var snaps := true                  ## attaches end to end with other walls and doors
@export var surface: StringName = &"wood"
@export var color := Color(0.6, 0.45, 0.28)

@export_group("Upkeep")
@export var repair_item: StringName = &"wood"
@export var repair_amount := 2             ## used per repair
@export var repair_fraction := 0.35        ## share of full health each repair restores
## Item id -> amount returned when dismantling a damaged structure (scaled by its health).
@export var salvage := {}

@export_group("Spikes")
@export var spike_damage := 18.0           ## per zombie, every `spike_interval`; for a wire fence, per shock
@export var spike_interval := 0.4
@export_group("Turret")
@export var turret_damage := 20.0
@export var turret_reach := 20.0
@export var turret_rounds := 120          ## in a new one, and the most it holds
@export var turret_load := 30              ## rounds put in at a time

@export_group("Spikes")
@export var spike_wear := 3.0              ## health the trap loses per zombie hurt
