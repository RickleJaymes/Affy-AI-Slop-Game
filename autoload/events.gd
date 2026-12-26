## Global signal bus. Systems emit and listen here so they never need direct references.
extends Node

const NOTICE_INFO := Color(0.9, 0.88, 0.82)
const NOTICE_ITEM := Color(0.75, 0.88, 0.6)
const NOTICE_WARN := Color(1.0, 0.6, 0.35)

# --- Player ---
signal player_stamina_changed(current: float, maximum: float)
signal player_landed(fall_speed: float)

# --- World / AI (used from M3 on) ---
## Something made a sound zombies can hear (gunshot, melee, footsteps when sprinting).
signal noise_emitted(position: Vector3, radius: float, source: Node)

## A new run begins (not one that is continued).
signal run_started
signal structure_built(structure: Structure)
signal night_started(day: int)
signal day_started(day: int)

# --- UI ---
signal pause_toggled(paused: bool)
## Short message for the HUD feed ("+30 Rifle Ammo", "Too heavy to carry").
signal notice(text: String, color: Color)
## Something went into the backpack (shown with its picture in the HUD feed).
signal item_gained(item: ItemData, count: int)
signal container_opened(container: LootContainer)
## A container was opened for the first time.
signal container_searched

# --- Cars ---
## Somebody dead got in the way.
signal run_over(data: ZombieData)
signal car_burning(car: Vehicle)

# --- Combat ---
## `weapon` is null when the hands are empty.
signal weapon_equipped(weapon: WeaponData)
signal ammo_changed(in_mag: int, reserve: int)
## A player attack damaged something. Drives hit markers and damage numbers.
signal hit_confirmed(position: Vector3, damage: float, headshot: bool, killed: bool)
signal reload_started(duration: float)

# --- Survival / horde ---
signal player_health_changed(current: float, maximum: float)
signal player_needs_changed(food: float, water: float)
signal player_damaged(info: DamageInfo)
signal player_died
signal zombie_killed(data: ZombieData, headshot: bool, position: Vector3)
## A special infected comes for the player for the first time in this run.
signal special_met(data: ZombieData)
signal boss_appeared(zombie: Zombie)
## A wave is coming in `seconds`.
signal wave_incoming(wave: int, seconds: float)
signal wave_started(wave: int, count: int)
signal wave_cleared(wave: int)
## The player jumped to the next wave instead of waiting `seconds`.
signal wait_skipped(seconds: float)
signal marked_day                  ## the blank one has told them
signal pack_called                 ## too much noise: some of them are on their way
signal quiet_kill
signal weapon_broke
signal item_crafted(id: StringName)
signal slept                       ## after a sleep in a shelter
## The last wave is beaten: the landing zone can be used.
## The player got out alive.
signal extracted
## Someone speaks (shown as a subtitle).
signal spoken(who: String, line: String, seconds: float)
