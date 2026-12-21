## Data for one weapon. Create .tres instances in resources/weapons/ and tweak numbers there.
class_name WeaponData
extends Resource

enum Kind { HITSCAN, MELEE }
## How the character holds it (drives the procedural arm pose).
enum Hold { RIFLE, PISTOL, MELEE }

@export var id: StringName
@export var display_name := "Weapon"
@export var kind := Kind.HITSCAN
@export var hold := Hold.RIFLE
## Scene with the weapon mesh. Guns need a Marker3D named "Muzzle". Barrel/blade points -Z.
@export var model: PackedScene

@export_group("Damage")
@export var damage := 25.0
@export var headshot_multiplier := 2.5
@export var range := 120.0
## Physics impulse applied to hit targets (ragdolls in M3).
@export var impact_force := 3.0

@export_group("Firing")
@export var fire_rate := 8.0          ## shots per second
@export var automatic := true
@export var pellets := 1              ## >1 for shotguns
@export var noise_radius := 45.0      ## zombies inside this radius hear the shot (M3)

@export_group("Ammo")
@export var ammo_type: StringName = &"rifle_ammo"
@export var mag_size := 30
@export var starting_reserve := 90    ## M2 only; M4 moves ammo into the inventory
@export var reload_time := 2.0

@export_group("Accuracy (degrees)")
@export var spread_hip := 2.2
@export var spread_aim := 0.35
@export var spread_move := 2.0        ## added at full sprint speed
@export var spread_air := 4.0
@export var spread_per_shot := 0.6    ## bloom added by each shot
@export var spread_max_bloom := 3.5
@export var spread_recovery := 6.0    ## bloom decay per second

@export_group("Recoil (degrees)")
@export var recoil_pitch := 0.9
@export var recoil_yaw := 0.35        ## random +/- range
@export var recoil_recovery := 0.65   ## fraction of vertical recoil that returns after firing
@export var aim_recoil_mult := 0.6

@export_group("Melee")
@export var swing_time := 0.6         ## full swing duration (seconds)
@export var hit_time := 0.2           ## when in the swing the hit lands
@export var melee_reach := 2.1
@export var melee_arc := 80.0         ## degrees
@export var stamina_cost := 14.0

@export_group("Handling")
@export var equip_time := 0.35
@export var aim_move_speed_mult := 1.0

@export_group("Audio")
@export var fire_sound: AudioStream
@export var reload_sound: AudioStream
@export var empty_sound: AudioStream
@export var fire_volume_db := 0.0


func is_melee() -> bool:
	return kind == Kind.MELEE


## Seconds between shots.
func fire_interval() -> float:
	return 1.0 / maxf(fire_rate, 0.01)
