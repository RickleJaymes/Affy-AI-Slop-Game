## One row of a wave's spawn table.
class_name ZombieSpawnEntry
extends Resource

@export var zombie: ZombieData
@export var min_wave := 1
@export var weight := 1.0
@export var weight_per_wave := 0.0   ## added for each wave after min_wave

@export var max_alive := 0           ## at the same time, 0 = any number


func weight_at(wave: int) -> float:
	return 0.0 if wave < min_wave else maxf(weight + weight_per_wave * (wave - min_wave), 0.0)
