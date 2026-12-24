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
@export var most_at_once := 240            ## whatever else says so: more would cost the frame rate
@export var alive_start := 0               ## cap in the first wave (0 = always max_alive)...
@export var alive_per_wave := 0            ## ...rising with each one
@export var last_wave := 0                 ## survive this many and you can leave (0 = no end)
@export var ambient_count := 8             ## wanderers on the map at the start

@export_group("Days")                      ## only used where there is a day/night cycle
@export var night_share := 0.62           ## part of the night over which the horde arrives
@export var day_wanderers := 12           ## loners kept on the map by day...
@export var day_wanderers_per_day := 2    ## ...growing each day
@export var max_wanderers := 26
@export_range(0, 1) var lurker_chance := 0.38   ## a zombie waiting inside at each marked spot
@export var pack_interval := 95.0         ## seconds between small daytime packs
@export var pack_size := 3

@export_group("Boss")
@export var boss: ZombieData               ## sent by the story, not by a night

@export_group("Scaling")
@export var health_per_wave := 0.05        ## +5% health per wave


func count_for(wave: int) -> int:
	return mini(base_count + count_per_wave * (wave - 1), max_count)


func alive_cap(wave: int) -> int:
	return max_alive if alive_start == 0 else mini(alive_start + alive_per_wave * (wave - 1), max_alive)


func interval_for(wave: int) -> float:
	return maxf(spawn_interval * pow(spawn_interval_decay, wave - 1), min_spawn_interval)


func health_multiplier(wave: int) -> float:
	return 1.0 + health_per_wave * maxi(wave - 1, 0)


## Random type for this wave. `count_of` tells how many of a type are alive already.
func pick(wave: int, count_of := Callable()) -> ZombieData:
	var total := 0.0
	for e in entries:
		total += e.weight_at(wave)
	var roll := randf() * total
	for e in entries:
		roll -= e.weight_at(wave)
		if roll <= 0.0 and e.weight_at(wave) > 0.0:
			if e.max_alive > 0 and count_of.is_valid() and count_of.call(e.zombie) >= e.max_alive:
				break
			return e.zombie
	return entries[0].zombie
