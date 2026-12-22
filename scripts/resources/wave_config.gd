## Difficulty curve for the horde spawner.
class_name WaveConfig
extends Resource

@export var entries: Array[ZombieSpawnEntry] = []

@export_group("Pacing")
@export var first_wave_delay := 15.0
@export var rest_time := 20.0
@export var spawn_interval := 0.9
@export var spawn_interval_decay := 0.92   ## multiplied in each wave
@export var min_spawn_interval := 0.15

@export_group("Size")
@export var base_count := 8
@export var count_per_wave := 5
@export var max_count := 120
@export var max_alive := 60                ## cap on zombies alive at once
@export var ambient_count := 8             ## wanderers on the map at the start

@export_group("Scaling")
@export var health_per_wave := 0.05        ## +5% health per wave

@export_group("Resupply (until loot arrives in M4)")
@export var ammo_reward := {&"rifle_ammo": 60, &"pistol_ammo": 18}


func count_for(wave: int) -> int:
	return mini(base_count + count_per_wave * (wave - 1), max_count)


func interval_for(wave: int) -> float:
	return maxf(spawn_interval * pow(spawn_interval_decay, wave - 1), min_spawn_interval)


func health_multiplier(wave: int) -> float:
	return 1.0 + health_per_wave * maxi(wave - 1, 0)


func pick(wave: int) -> ZombieData:
	var total := 0.0
	for e in entries:
		total += e.weight_at(wave)
	var roll := randf() * total
	for e in entries:
		roll -= e.weight_at(wave)
		if roll <= 0.0 and e.weight_at(wave) > 0.0:
			return e.zombie
	return entries[0].zombie
