## Global signal bus. Systems emit and listen here so they never need direct references.
extends Node

# --- Player ---
signal player_stamina_changed(current: float, maximum: float)
signal player_landed(fall_speed: float)

# --- World / AI (used from M3 on) ---
## Something made a sound zombies can hear (gunshot, melee, footsteps when sprinting).
signal noise_emitted(position: Vector3, radius: float, source: Node)

# --- UI ---
signal pause_toggled(paused: bool)

# --- Combat ---
signal weapon_equipped(weapon: WeaponData)
signal ammo_changed(in_mag: int, reserve: int)
## A player attack damaged something. Drives hit markers and damage numbers.
signal hit_confirmed(position: Vector3, damage: float, headshot: bool, killed: bool)
signal reload_started(duration: float)

# --- Survival / horde ---
signal player_health_changed(current: float, maximum: float)
signal player_damaged(info: DamageInfo)
signal player_died
signal zombie_killed(data: ZombieData, headshot: bool)
## A wave is coming in `seconds`.
signal wave_incoming(wave: int, seconds: float)
signal wave_started(wave: int, count: int)
signal wave_cleared(wave: int)
