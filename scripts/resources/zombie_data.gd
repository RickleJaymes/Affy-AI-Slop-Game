## Data for one zombie type. Instances live in resources/zombies/.
class_name ZombieData
extends Resource

## Everybody there is, in an order all players share.
const KINDS: Array[StringName] = [&"walker", &"runner", &"tank", &"pouncer", &"retcher", &"wailer", &"gasbag", &"hardcase", &"foreman", &"stiff", &"fresh", &"kyle"]

static var _kinds: Array[ZombieData] = []

@export var id: StringName
@export var display_name := "Zombie"

@export_group("Health")
@export var max_health := 100.0
@export var stagger_threshold := 45.0   ## recent damage needed to interrupt it
@export var stagger_time := 0.55
@export var knockback := 1.0            ## multiplier on weapon impulse

@export_group("Movement")
@export var wander_speed := 0.8
@export var chase_speed := 2.2
@export var speed_variation := 0.15     ## +/- fraction rolled per zombie
@export var acceleration := 6.0
@export var turn_speed := 6.0

@export_group("Attack")
@export var damage := 18.0
@export var structure_damage := 14.0    ## per blow against walls, doors and barricades
@export var attack_range := 1.35
@export var arrival := 0.5              ## seconds it stands there with raised arms before the first blow
@export var attack_windup := 0.45       ## seconds before the blow lands (time to dodge)
@export var lunge_speed := 6.9          ## metres per second over the last steps; a sprint is 5.7
@export var attack_duration := 1.1      ## full attack including recovery

@export_group("Special")
@export var special: SpecialData
@export var elite := false              ## stands out on the map, never in the plain crowd
@export var boss := false               ## health bar across the screen
@export_multiline var tip := ""         ## shown the first time one comes for you
## Share of bullet damage that gets through from the front; behind, there is no armour.
@export_range(0, 1) var armor_body := 1.0
@export_range(0, 1) var armor_head := 1.0

@export_group("Senses")
@export var sight_range := 17.0
@export var sight_fov := 104.0          ## degrees
@export var hearing := 1.0              ## multiplier on noise radius
@export var memory := 6.0               ## seconds it keeps hunting after losing sight

@export_group("Loot")
@export var loot: LootTable
@export_range(0, 1) var loot_chance := 0.15

@export_group("Reward")
@export var xp := 10

@export_group("Looks")
@export var height_scale := 1.0
@export var width_scale := 1.0
@export var limp := 0.5                 ## 0 = clean stride, 1 = heavy limp
## Sculpted bodies to pick from, and clothing and skin colours to mix at random.
@export var bodies: Array[CharacterBody] = []
@export var skins: Array[Color] = [Color(0.45, 0.52, 0.38)]
@export var tops: Array[Color] = [Color(0.35, 0.3, 0.28)]
@export var bottoms: Array[Color] = [Color(0.2, 0.2, 0.24)]
@export var accents: Array[Color] = [Color(0.44, 0.235, 0.19)]   ## bandanas, sacs, armour paint
@export var voice_pitch := 1.0


static func by_number(number: int) -> ZombieData:
	if _kinds.is_empty():
		for kind in KINDS:
			_kinds.append(load("res://resources/zombies/%s.tres" % kind))
	return _kinds[number] if number >= 0 and number < _kinds.size() else null


static func number_of(data: ZombieData) -> int:
	return maxi(KINDS.find(data.id), 0)
