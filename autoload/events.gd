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
