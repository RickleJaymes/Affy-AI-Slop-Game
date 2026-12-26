## Data for one weapon. Create .tres instances in resources/weapons/ and tweak numbers there.
class_name WeaponData
extends Resource

enum Kind { HITSCAN, MELEE }
## How the character holds it (drives the procedural arm pose).
enum Hold { RIFLE, PISTOL, MELEE, TWO_HANDED, DUAL }
enum Reload { MAGAZINE, STICK, PISTOL, SHELLS, QUAD, SNIPER, CYLINDER, DUAL, BOX, CROSSBOW, BOW }
## Clips of each reload style; the shotguns repeat the middle one until the tube is full.
const RELOADS := {
	Reload.MAGAZINE: [&"magazine"], Reload.STICK: [&"stick"], Reload.PISTOL: [&"pistol"], Reload.SNIPER: [&"sniper"], Reload.CYLINDER: [&"cylinder"],
	Reload.DUAL: [&"dual"], Reload.BOX: [&"box"], Reload.CROSSBOW: [&"crossbow"], Reload.BOW: [&"bow"],
	Reload.SHELLS: [&"shells_start", &"shells_load", &"shells_end"], Reload.QUAD: [&"quad_start", &"quad_load", &"quad_end"],
}

@export var id: StringName
@export var display_name := "Weapon"
@export var kind := Kind.HITSCAN
@export var hold := Hold.RIFLE
@export var grip_slack := 0.0          ## how far back along the fore-end the support hand may go, metres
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
@export var noise_radius := 45.0      ## zombies inside this radius hear the shot
@export var cycle: StringName = &""   ## clip played after every shot (pump, bolt_action)
@export var pierce := 0               ## bodies a shot goes through before it stops
@export var falloff_from := 0.0       ## full damage up to here, 40% at `range`; 0 = no falloff
@export var tracer := true
@export var beam := false             ## a bolt of lightning instead of a tracer
@export var modifiers := {}           ## what it does for whoever holds it, see PlayerRole.STATS
@export var recover := 0.0            ## chance to get the round back from what it hit

@export_group("Ammo")
@export var ammo_type: StringName = &"rifle_ammo"   ## id of the ammo ItemData
@export var mag_size := 30
@export var reload_time := 2.0        ## from empty to full
@export var reload := Reload.MAGAZINE
@export var shells_per_load := 1      ## shotguns: how many go in at once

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
@export var swings: Array[StringName] = [&"slash", &"backhand", &"chop"]   ## combo, see WeaponClips
@export var max_targets := 3           ## the first takes all of it, the others what is left of the blow
@export var recovery := 0.3            ## seconds after a blow before the hands are free again, longer if it hit nobody
@export var takedown_time := 0.0      ## seconds for a quiet kill from behind; 0 = no good for that
@export var lasts := 0                ## blows until it breaks; 0 = for ever

@export_group("Handling")
@export var equip_time := 0.35
@export var aim_move_speed_mult := 1.0
@export var zoom := 1.0               ## extra magnification down the sights
@export var scope := false            ## look through a scope while aiming

@export_group("Audio")
@export var fire_sound: AudioStream
@export var empty_sound: AudioStream
@export var fire_volume_db := 0.0


func is_melee() -> bool:
	return kind == Kind.MELEE


## Loads shell by shell, so it can be cut short to fire.
func loads_singly() -> bool:
	return RELOADS[reload].size() > 1


## Seconds between shots.
func fire_interval() -> float:
	return 1.0 / maxf(fire_rate, 0.01)
