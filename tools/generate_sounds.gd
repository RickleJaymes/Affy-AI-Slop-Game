## Synthesizes weapon, item and building sounds into assets/audio/generated/*.wav.
## Voices, footsteps, ambience and music come from tools/art/sounds.py.
## Run: godot --headless --path . --script tools/generate_sounds.gd
## Replace any file with a CC0 recording of the same name to upgrade the sound (log it in ASSETS_LICENSES.md).
extends SceneTree

const RATE := 44100
const OUT := "res://assets/audio/generated/"

var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 7
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save("rifle_shot", _gunshot(0.7, 0.35, 65.0, 9.0))
	_save("pistol_shot", _gunshot(0.45, 0.6, 95.0, 14.0))
	_save("dry_fire", _click(0.05, 3200.0, 0.5))
	_save("mag_out", _mech(0.18, [0.0, 0.06], 1800.0))
	_save("mag_in", _mech(0.25, [0.0, 0.1, 0.16], 1400.0))
	_save("melee_swing", _whoosh(0.32))
	_save("melee_hit", _thud(0.25, 85.0))
	_save("impact_world", _click(0.09, 1600.0, 0.9))
	_save("impact_flesh", _thud(0.14, 120.0))
	_save("hit_marker", _tone(0.045, 2600.0, 0.35))
	_save("kill_marker", _tone(0.09, 1700.0, 0.4))
	_save("player_hurt", _thud(0.22, 110.0))
	_save("item_pickup", _mech(0.12, [0.0, 0.05], 1500.0))
	_save("item_drop", _thud(0.18, 140.0))
	_save("container_open", _mech(0.45, [0.0, 0.12, 0.3], 520.0))
	_save("use_bandage", _rustle(1.2, [0.0, 0.4, 0.8], 0.35))
	_save("use_eat", _rustle(1.0, [0.0, 0.25, 0.5, 0.75], 0.6))
	_save("use_drink", _gulps(1.2, 3))
	_save("build_place", _mech(0.35, [0.0, 0.11, 0.22], 420.0))
	_save("craft_done", _mech(0.3, [0.0, 0.09, 0.2], 1100.0))
	_save("structure_hit_wood", _thud(0.22, 170.0))
	_save("structure_hit_metal", _clang(0.5, 310.0))
	_save("structure_break", _crash(0.9))
	_save("door", _mech(0.4, [0.0, 0.25], 260.0))
	rng.seed = 11
	_save("explosion", _explosion(1.8))
	_save("slam", _thud(0.5, 48.0))
	_save("zap", _zap(0.7))
	_save("sentry_shot", _gunshot(0.22, 0.75, 130.0, 24.0))
	_save("sentry_off", _sweep(0.6, 900.0, 180.0, 0.35, 4.0))
	_save("skill_surge", _sweep(0.55, 140.0, 620.0, 0.55, 3.0))
	_save("skill_ready", _sweep(0.16, 900.0, 1350.0, 0.3, 14.0))
	_save("vanish", _breath(0.9))
	_save("decoy_beep", _beep(0.32))
	_save("level_up", _chime([392.0, 523.25, 659.25, 783.99]))
	_save("bolt_back", _rack(0.2, 900.0, 2300.0))
	_save("bolt_home", _rack(0.22, 2100.0, 700.0))
	_save("rotor", _rotor(2.0, 11.0, 0.85))
	_rotor(1.5, 26.0, 0.5)              # not needed any more, but it keeps the dice in step for the rest
	_save("thunder_1", _thunder(5.0, 0.25))
	_save("thunder_2", _thunder(6.0, 0.9))
	_save("rain", _rain(4.0))
	_save("crow", _crow())
	rng.seed = 23
	_save("shotgun_shot", _gunshot(0.95, 0.22, 48.0, 6.5))
	_save("spas_shot", _gunshot(0.7, 0.3, 56.0, 9.0))
	_save("sniper_shot", _gunshot(1.5, 0.5, 40.0, 4.5))
	_save("revolver_shot", _gunshot(0.85, 0.5, 62.0, 7.5))
	_save("smg_shot", _gunshot(0.32, 0.7, 120.0, 19.0))
	_save("lmg_shot", _gunshot(0.6, 0.3, 58.0, 10.0))
	_save("crossbow_shot", _twang(0.4))
	_save("mag_slap", _mech(0.12, [0.0, 0.012], 620.0))
	_save("bolt_slap", _rack(0.16, 2500.0, 500.0))
	_save("shell_in", _mech(0.14, [0.0, 0.07], 1150.0))
	_save("pump_back", _rack(0.17, 600.0, 1500.0))
	_save("pump_home", _rack(0.2, 1300.0, 480.0))
	_save("cylinder", _mech(0.34, [0.0, 0.05, 0.09, 0.125, 0.155, 0.18, 0.2, 0.3], 2400.0))
	_save("casings", _mech(0.5, [0.0, 0.07, 0.11, 0.19, 0.24, 0.33, 0.41], 3900.0))
	_save("string_creak", _creak(0.55))
	_save("slam_swing", _whoosh(0.5))
	_save("glass_break", _glass(0.7))
	_save("acid_spit", _rustle(0.6, [0.0, 0.12, 0.2], 0.75))
	_save("acid_splash", _rustle(0.7, [0.0, 0.05, 0.16, 0.3], 0.9))
	_save("gas_burst", _breath(1.1))
	_save("wail", _wail(1.9))
	_save("reward", _chime([329.63, 493.88, 659.25]))
	_save("radio", _radio(0.7))
	_save("note", _rustle(0.5, [0.0, 0.18], 0.85))
	rng.seed = 41
	_save("engine_run", _engine(1.0))
	_save("engine_start", _starter(1.5, true))
	_save("engine_fail", _starter(1.5, false))
	_save("horn", _horn(0.6))
	_save("siren", _siren(3.2))
	_save("tire_skid", _skid(1.2))
	_save("car_crash", _car_crash(1.0))
	_save("car_squash", _car_squash(0.38))
	_save("generator", _engine(0.8, 45.0, 0.35))
	_save("fence_zap", _zap(0.35))
	rng.seed = 57
	_save("choir_shot", _gunshot(0.34, 0.8, 104.0, 17.0))
	_save("judgement_shot", _gunshot(1.3, 0.55, 44.0, 5.0))
	_save("night_shot", _silenced(0.3))
	_save("power_shot", _discharge(1.3))
	rng.seed = 58
	_save("incoming", _incoming(1.05))
	_save("dead_air", _radio_scream(1.5))
	rng.seed = 59
	_save("m4_shot", _gunshot(0.52, 0.55, 82.0, 13.0))
	rng.seed = 60
	_save("aa12_shot", _gunshot(0.55, 0.26, 50.0, 10.0))
	rng.seed = 61
	_save("hack", _modem(0.75, 0.0))
	_save("hack_crash", _modem(0.6, 1.0))
	_save("drone_hum", _drone(1.0))
	_save("firewall_up", _shield(0.9))
	_save("undo", _undo(0.8))
	print("generate_sounds: done")
	quit()


func _gunshot(length: float, brightness: float, thump_hz: float, decay: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp_tail := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * brightness            # crack: bright, fast decay
		lp_tail += (noise - lp_tail) * 0.04        # rumble tail: dark, slow decay
		var crack := lp * exp(-t * decay * 2.2)
		var thump := sin(TAU * thump_hz * t * (1.0 - t * 0.6)) * exp(-t * 18.0)
		var tail := lp_tail * exp(-t * 4.0) * 3.0
		var attack := minf(t * RATE / 40.0, 1.0)
		out[i] = (crack * 0.9 + thump * 0.8 + tail * 0.45) * attack
	return _normalize(out, 0.95)


## A mortar shell on its way down.
func _incoming(length: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		phase += lerpf(1900.0, 620.0, t / length) / RATE
		out[i] = (sin(TAU * phase) * 0.7 + sin(TAU * phase * 1.01) * 0.3 + rng.randf_range(-0.12, 0.12)) * minf(t * 4.0, 1.0) * clampf((length - t) * 12.0, 0.0, 1.0)
	return _normalize(out, 0.55)


## Feedback and static from every radio at once.
## Two computers shaking hands, or falling out (sour = 1).
func _modem(length: float, sour: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	var hz := 1200.0
	var phase := 0.0
	var low := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		if i % 1470 == 0:
			hz = [980.0, 1180.0, 1650.0, 1850.0, 2250.0][rng.randi() % 5] * lerpf(1.0, 1.0 - 0.75 * u, sour)
		phase += TAU * hz / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.35)
		out[i] = (tanh(sin(phase) * lerpf(1.0, 3.0, sour)) * 0.5 + low * lerpf(0.12, 0.7 * u, sour)) * minf(u * 40.0, 1.0) * minf((1.0 - u) * 6.0, 1.0)
	return _normalize(out, 0.55)


## Four small rotors, a little out of step. Whole numbers of beats, so that it loops.
func _drone(length: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	for i in out.size():
		var t := float(i) / RATE
		var v := 0.0
		for hz: float in [176.0, 181.0, 187.0, 190.0]:
			v += sin(TAU * hz * t) * 0.5 + sin(TAU * hz * 2.0 * t + 1.0) * 0.35 + sin(TAU * hz * 5.0 * t) * 0.12
		out[i] = tanh(v * 0.6) * (0.8 + 0.2 * sin(TAU * 11.0 * t))
	return _normalize(out, 0.5)


## A hum that slams shut.
func _shield(length: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		phase += TAU * (70.0 + 340.0 * minf(t * 4.5, 1.0) * exp(-maxf(t - 0.22, 0.0) * 6.0)) / RATE
		out[i] = (tanh(sin(phase) * 2.0) * 0.6 + sin(phase * 3.02) * 0.25 + rng.randf_range(-1.0, 1.0) * 0.16 * exp(-absf(t - 0.22) * 14.0)) * minf(t * 20.0, 1.0) * exp(-maxf(t - 0.25, 0.0) * 5.0)
	return _normalize(out, 0.7)


## Something played backwards, and a click at the end.
func _undo(length: float) -> PackedFloat32Array:
	var out := _chime([659.25, 493.88, 392.0])
	out.resize(int(length * RATE))
	out.reverse()
	for i in out.size():
		var u := float(i) / out.size()
		out[i] = out[i] * u * u + rng.randf_range(-1.0, 1.0) * 0.10 * u * u * u
	return _normalize(out, 0.7)


func _radio_scream(length: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	var phase := 0.0
	var held := 0.0
	for i in out.size():
		var t := float(i) / RATE
		phase += (1250.0 + 380.0 * sin(TAU * 7.0 * t) - 420.0 * t) / RATE
		if i % 9 == 0:
			held = rng.randf_range(-1.0, 1.0)
		out[i] = (tanh(sin(TAU * phase) * 2.5) * 0.45 + held * 0.4 + signf(sin(TAU * 55.0 * t)) * 0.18) * minf(t * 30.0, 1.0) * exp(-t * 2.2)
	return _normalize(out, 0.8)


## A can on the barrel: a dull cough and the clack of the bolt.
func _silenced(length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.16
		out[i] = lp * exp(-t * 38.0) * 2.2 + sin(TAU * 92.0 * t) * exp(-t * 34.0) * 0.8 + noise * 0.22 * exp(-absf(t - 0.055) * 260.0)
	return _normalize(out, 0.62)


## A substation letting go: crack, buzz and thunder.
func _discharge(length: float) -> PackedFloat32Array:
	var shot := _gunshot(length, 0.7, 38.0, 5.0)
	var phase := 0.0
	for i in shot.size():
		var t := float(i) / RATE
		phase += (2600.0 * exp(-t * 16.0) + 120.0) / RATE
		var buzz := signf(sin(TAU * 60.0 * t)) * rng.randf_range(0.2, 1.0) * exp(-t * 5.5)
		shot[i] = shot[i] * 0.75 + sin(TAU * phase) * exp(-t * 9.0) * 0.45 + buzz * 0.3
	return _normalize(shot, 0.95)


## Bow string: a low pluck and the slap of the limbs.
func _twang(length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		out[i] = sin(TAU * (115.0 + 40.0 * exp(-t * 30.0)) * t) * exp(-t * 16.0) + sin(TAU * 342.0 * t) * 0.35 * exp(-t * 26.0) + rng.randf_range(-1, 1) * 0.8 * exp(-t * 95.0)
	return _normalize(out, 0.7)


## Rope under load: ticks that come faster and higher.
func _creak(length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var ring := 0.0
	for i in n:
		var u := float(i) / n
		phase += lerpf(28.0, 75.0, u) / RATE
		if phase >= 1.0:
			phase -= 1.0
			ring = 1.0
		ring *= 0.9965
		out[i] = ring * sin(TAU * lerpf(420.0, 760.0, u) * i / RATE) * sin(PI * minf(u * 1.1, 1.0))
	return _normalize(out, 0.4)


## A scream that tears upwards: several detuned voices with a rough edge.
func _wail(length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phases := [0.0, 0.0, 0.0]
	var lp := 0.0
	for i in n:
		var u := float(i) / n
		var pitch := lerpf(520.0, 1080.0, smoothstep(0.0, 0.35, u)) * (1.0 - 0.35 * smoothstep(0.7, 1.0, u)) * (1.0 + 0.03 * sin(u * 95.0))
		var v := 0.0
		for k in 3:
			phases[k] += pitch * [1.0, 1.017, 1.498][k] / RATE
			v += (fmod(phases[k], 1.0) * 2.0 - 1.0) * [0.5, 0.45, 0.25][k]
		lp += (v * (0.75 + 0.25 * sin(TAU * 38.0 * i / RATE)) + rng.randf_range(-1, 1) * 0.35 - lp) * 0.28
		out[i] = lp * smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.75, 1.0, u))
	return _normalize(out, 0.8)


## A bottle bursting: a crack, then shards ringing at random pitches.
func _glass(length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in int(0.05 * RATE):
		out[i] = rng.randf_range(-1, 1) * exp(-float(i) / RATE * 70.0)
	for s in 26:
		var start := int(pow(rng.randf(), 2.0) * length * 0.6 * RATE)
		var hz := rng.randf_range(2400.0, 7800.0)
		for i in range(start, mini(start + int(0.12 * RATE), n)):
			var t := float(i - start) / RATE
			out[i] += sin(TAU * hz * t) * 0.16 * exp(-t * 45.0)
	return _normalize(out, 0.75)


## Radio opening up: a squelch and a bit of static.
func _radio(length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1, 1)
		lp += (noise - lp) * 0.4
		var beep := sin(TAU * 1250.0 * t) * float(t < 0.07) + sin(TAU * 980.0 * t) * float(t > 0.08 and t < 0.14)
		out[i] = beep * 0.5 + (noise - lp) * 0.35 * exp(-t * 3.0)
	return _normalize(out, 0.45)


func _click(length: float, hz: float, noise_amt: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		out[i] = (sin(TAU * hz * t) * (1.0 - noise_amt) + rng.randf_range(-1, 1) * noise_amt) * exp(-t * 60.0)
	return _normalize(out, 0.7)


func _mech(length: float, clicks: Array, hz: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for c in clicks:
		var start := int(c * RATE)
		for i in range(start, mini(start + int(0.04 * RATE), n)):
			var t := float(i - start) / RATE
			out[i] += (sin(TAU * hz * t) * 0.5 + rng.randf_range(-1, 1) * 0.6) * exp(-t * 90.0)
	return _normalize(out, 0.6)


## Steel sliding on steel, ending in a hard clack.
func _rack(length: float, from_hz: float, to_hz: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var hit := int(n * 0.38)
	var lp := 0.0
	for i in n:
		var noise := rng.randf_range(-1, 1)
		lp += (noise - lp) * 0.5
		if i < hit:
			var u := float(i) / hit
			out[i] = (noise - lp) * 0.35 * sin(PI * u) * (0.6 + 0.4 * sin(u * 90.0))
		else:
			var t := float(i - hit) / RATE
			out[i] = (sin(TAU * lerpf(from_hz, to_hz, 0.5) * t) * 0.6 + sin(TAU * 310.0 * t) * 0.7 + noise * 0.7) * exp(-t * 70.0)
	return _normalize(out, 0.75)


## Short bursts of filtered noise: cloth, wrappers, chewing.
func _rustle(length: float, bursts: Array, brightness: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for b in bursts:
		var start := int(b * RATE)
		var lp := 0.0
		for i in range(start, mini(start + int(0.22 * RATE), n)):
			var u := float(i - start) / (0.22 * RATE)
			lp += (rng.randf_range(-1, 1) - lp) * brightness
			out[i] += lp * sin(PI * u) * (0.6 + 0.4 * sin(u * 70.0))
	return _normalize(out, 0.5)


## Swallowing: short tones that rise in pitch.
func _gulps(length: float, amount: int) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for g in amount:
		var start := int(g * length / amount * RATE)
		var phase := 0.0
		for i in range(start, mini(start + int(0.16 * RATE), n)):
			var u := float(i - start) / (0.16 * RATE)
			phase += TAU * lerpf(160.0, 380.0, u * u) / RATE
			out[i] += sin(phase) * sin(PI * u)
	return _normalize(out, 0.5)


## Struck sheet metal: a few unrelated tones ringing out.
func _clang(length: float, hz: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var ring := sin(TAU * hz * t) + 0.6 * sin(TAU * hz * 2.76 * t) + 0.4 * sin(TAU * hz * 4.1 * t)
		out[i] = ring * exp(-t * 11.0) + rng.randf_range(-1, 1) * exp(-t * 90.0)
	return _normalize(out, 0.7)


## Splintering: a thud followed by a scatter of small cracks.
func _crash(length: float) -> PackedFloat32Array:
	var out := _thud(length, 80.0)
	for c in 14:
		var start := int(rng.randf_range(0.0, length * 0.6) * RATE)
		var strength := rng.randf_range(0.2, 0.7)
		for i in range(start, mini(start + int(0.05 * RATE), out.size())):
			out[i] += rng.randf_range(-1, 1) * strength * exp(-float(i - start) / RATE * 80.0)
	return _normalize(out, 0.85)


func _whoosh(length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / length / RATE
		var cutoff := 0.02 + 0.25 * sin(PI * t)
		lp += (rng.randf_range(-1, 1) - lp) * cutoff
		out[i] = lp * pow(sin(PI * t), 2.0)
	return _normalize(out, 0.6)


func _thud(length: float, hz: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp += (rng.randf_range(-1, 1) - lp) * 0.15
		out[i] = sin(TAU * hz * t) * exp(-t * 25.0) + lp * exp(-t * 40.0) * 1.5
	return _normalize(out, 0.85)


func _tone(length: float, hz: float, vol: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		out[i] = sin(TAU * hz * t) * minf(t * 2000.0, 1.0) * exp(-t * 40.0)
	return _normalize(out, vol)


func _explosion(length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var low := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1, 1)
		low += (noise - low) * lerpf(0.35, 0.02, minf(t * 1.6, 1.0))
		phase += TAU * lerpf(75.0, 28.0, minf(t * 2.0, 1.0)) / RATE
		out[i] = noise * exp(-t * 45.0) * 0.8 + low * exp(-t * 3.2) * 1.9 + sin(phase) * exp(-t * 4.5) * 1.1
	return _normalize(out, 0.97)


## Crackling electricity: buzz broken up at random.
func _zap(length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var gate := 1.0
	for i in n:
		var t := float(i) / RATE
		if i % 220 == 0:
			gate = rng.randf_range(0.1, 1.0)
		var buzz := signf(sin(TAU * 118.0 * t)) * 0.4 + sin(TAU * 2360.0 * t + sin(TAU * 118.0 * t) * 5.0) * 0.4
		out[i] = (buzz + rng.randf_range(-1, 1) * 0.5) * gate * exp(-t * 5.0)
	return _normalize(out, 0.7)


func _sweep(length: float, from_hz: float, to_hz: float, peak: float, decay: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var u := float(i) / n
		phase += TAU * lerpf(from_hz, to_hz, u) / RATE
		out[i] = (sin(phase) + 0.35 * sin(phase * 2.01)) * minf(u * 20.0, 1.0) * exp(-u * length * decay) * (1.0 - u)
	return _normalize(out, peak)


func _breath(length: float) -> PackedFloat32Array:
	var out := _whoosh(length)
	for i in out.size():
		out[i] += sin(TAU * 210.0 * float(i) / RATE) * 0.1 * sin(PI * float(i) / out.size())
	return _normalize(out, 0.55)


func _beep(length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var hz := 1480.0 if fmod(t, 0.16) < 0.08 else 1110.0
		out[i] = (signf(sin(TAU * hz * t)) * 0.4 + sin(TAU * hz * t)) * minf((length - t) * 40.0, 1.0)
	return _normalize(out, 0.6)


func _chime(notes: Array) -> PackedFloat32Array:
	var n := int(1.3 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for k in notes.size():
		var start := int(k * 0.085 * RATE)
		for i in range(start, n):
			var t := float(i - start) / RATE
			out[i] += (sin(TAU * notes[k] * t) + 0.3 * sin(TAU * notes[k] * 2.0 * t)) * minf(t * 200.0, 1.0) * exp(-t * 4.5)
	return _normalize(out, 0.6)


## Something heavy that turns: a dull beat over rushing air. Loops cleanly.
func _rotor(length: float, beats: float, air: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var low := 0.0
	var mid := 0.0
	for i in n:
		var t := float(i) / RATE
		var beat := fmod(t * beats, 1.0)
		var noise := rng.randf_range(-1, 1)
		low += (noise - low) * 0.03
		mid += (noise - mid) * 0.18
		var pulse := exp(-beat * 5.5)
		out[i] = low * (1.2 + 5.0 * pulse) + mid * air * (0.18 + 0.6 * pulse) + sin(TAU * beats * 4.0 * t) * 0.16 + sin(beat * PI) * 0.12
	return _normalize(out, 0.85)


## Steady rain with drops picked out of it. The end is blended into the start so it loops.
func _rain(length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var tail := int(0.4 * RATE)
	var raw := PackedFloat32Array()
	raw.resize(n + tail)
	var low := 0.0
	var drop := 0.0
	var hz := 2000.0
	for i in n + tail:
		var noise := rng.randf_range(-1, 1)
		low += (noise - low) * 0.32
		if rng.randf() < 0.004:
			drop = rng.randf_range(0.2, 0.8)
			hz = rng.randf_range(1400.0, 4200.0)
		drop *= 0.994
		raw[i] = low * 0.55 + noise * 0.12 + sin(TAU * hz * i / RATE) * drop * 0.12
	var out := raw.slice(0, n)
	for i in tail:
		var u := float(i) / tail
		out[i] = raw[i] * sqrt(u) + raw[n + i] * sqrt(1.0 - u)
	return _normalize(out, 0.6)


## Three hoarse calls.
func _crow() -> PackedFloat32Array:
	var n := int(1.5 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for caw in 3:
		var start := int(caw * 0.46 * RATE)
		var phase := 0.0
		for i in int(0.32 * RATE):
			var u := i / (0.32 * RATE)
			phase += TAU * (620.0 - 170.0 * u + 25.0 * sin(u * 60.0)) / RATE
			var rasp := 0.55 + 0.45 * signf(sin(phase * 0.13))
			out[start + i] += (signf(sin(phase)) * 0.4 + sin(phase * 2.0) * 0.5 + rng.randf_range(-0.5, 0.5)) * rasp * sin(PI * pow(u, 0.6))
	return _normalize(out, 0.6)


## A crack and a long roll. `far` 0 close by, 1 miles away.
func _thunder(length: float, far: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var low := 0.0
	var deep := 0.0
	var rolls: Array[Vector2] = []
	for i in 7:
		rolls.append(Vector2(rng.randf_range(0.0, length * 0.55), rng.randf_range(0.4, 1.0)))
	for i in n:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1, 1)
		low += (noise - low) * lerpf(0.09, 0.03, far)
		deep += (low - deep) * 0.05
		var env := 0.0
		for r in rolls:
			env += r.y * exp(-maxf(t - r.x, 0.0) * 1.7) * smoothstep(r.x - 0.12, r.x, t)
		out[i] = (low * 0.6 + deep * 3.0) * env * minf((length - t) * 1.2, 1.0) + noise * exp(-t * 14.0) * (1.0 - far) * 0.7
	return _normalize(out, 0.9)


# ---------------------------------------------------------------- cars

## A big engine turning over: `beats` strokes per second, no two alike. Loops cleanly (whole strokes).
func _engine(length: float, beats := 60.0, air := 0.22) -> PackedFloat32Array:
	var n := int(length * RATE)
	var strokes := roundi(length * beats)
	var loud := PackedFloat32Array()
	for i in strokes:
		loud.append([1.0, 0.72, 0.9, 0.62][i % 4] * rng.randf_range(0.93, 1.07))
	var tail := int(0.1 * RATE)
	var hiss := PackedFloat32Array()
	hiss.resize(n + tail)
	var low := 0.0
	for i in n + tail:
		low += (rng.randf_range(-1, 1) - low) * 0.12
		hiss[i] = low
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var at := float(i) / n * strokes
		var beat := fmod(at, 1.0)
		var k := loud[int(at) % strokes]
		var noise := hiss[i] if i >= tail else lerpf(hiss[n + i], hiss[i], float(i) / tail)
		var thump := exp(-beat * 5.0) * sin(beat * TAU * 1.5) * k
		out[i] = thump + 0.35 * sin(TAU * at * 0.5) + 0.22 * sin(TAU * at * 2.0 + k) * k + noise * air * (1.0 + 3.0 * exp(-beat * 4.0) * k)
	return _soft(out, 1.6, 0.8)


## The starter whines; then it catches, or gives up.
func _starter(length: float, catches: bool) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var roar := 0.0
	var low := 0.0
	for i in n:
		var u := float(i) / n
		low += (rng.randf_range(-1, 1) - low) * 0.15
		var crank := 1.0 - smoothstep(0.42, 0.5, u) if catches else 1.0 - smoothstep(0.85, 1.0, u)
		var rate := 11.0 if catches else lerpf(9.5, 5.0, u)
		phase += rate / RATE
		var beat := fmod(phase, 1.0)
		out[i] = crank * (sin(TAU * phase * 22.0) * 0.3 * (0.5 + 0.5 * sin(PI * beat)) + low * exp(-beat * 5.0) * 1.6 + sin(TAU * phase * 6.0) * 0.4 * exp(-beat * 4.0))
		if catches and u > 0.42:
			var v := (u - 0.42) / 0.58
			roar += lerpf(38.0, 92.0, sin(PI * minf(v * 1.3, 1.0))) / RATE
			var b := fmod(roar, 1.0)
			out[i] += (exp(-b * 5.0) * sin(b * TAU * 1.5) * 1.5 + 0.4 * sin(TAU * roar * 0.5) + low * 0.8 * exp(-b * 4.0)) * smoothstep(0.0, 0.1, v) * (1.0 - smoothstep(0.7, 1.0, v))
	return _soft(out, 1.4, 0.75)


## Two notes that don't quite agree.
func _horn(length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		var v := (fmod(t * 349.0, 1.0) + fmod(t * 441.0, 1.0) - 1.0) * 0.6 + signf(sin(TAU * 349.0 * t)) * 0.2
		low += (v - low) * 0.35
		out[i] = low * minf(t * 60.0, 1.0) * minf((length - t) * 25.0, 1.0)
	return _normalize(out, 0.75)


## Up and down once. A whole number of waves, so it loops.
func _siren(length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var turns := PackedFloat64Array()
	turns.resize(n + 1)
	for i in n:
		turns[i + 1] = turns[i] + lerpf(560.0, 1350.0, pow(0.5 - 0.5 * cos(TAU * i / n), 0.8)) / RATE
	var fit := roundf(turns[n]) / turns[n]
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var p := turns[i] * fit
		out[i] = sin(TAU * p) + 0.35 * sin(TAU * p * 2.0) + 0.2 * sin(TAU * p * 3.0)
	return _soft(out, 1.5, 0.6)


## Rubber on asphalt: noise squeezed into a few hoarse notes.
func _skid(length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var tail := int(0.2 * RATE)
	var raw := PackedFloat32Array()
	raw.resize(n + tail)
	var a := [0.0, 0.0, 0.0]
	var v := [0.0, 0.0, 0.0]
	for i in n + tail:
		var noise := rng.randf_range(-1, 1)
		var wobble := 1.0 + 0.03 * sin(TAU * 7.0 * i / RATE) + 0.02 * sin(TAU * 13.0 * i / RATE)
		for k in 3:                              # resonators
			var w: float = TAU * [780.0, 1130.0, 1720.0][k] * wobble / RATE
			v[k] += (noise - a[k]) * w - v[k] * 0.045
			a[k] += v[k] * w
			raw[i] += a[k] * [1.0, 0.8, 0.4][k]
		raw[i] += noise * 0.08
	var out := raw.slice(0, n)
	for i in tail:
		var u := float(i) / tail
		out[i] = raw[i] * sqrt(u) + raw[n + i] * sqrt(1.0 - u)
	return _soft(out, 1.2, 0.6)


## A dull blow, bending sheet metal, glass on the road.
func _car_crash(length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := _glass(length)
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		low += (rng.randf_range(-1, 1) - low) * 0.22
		var groan := sin(TAU * (210.0 - 90.0 * t) * t) * sin(TAU * 317.0 * t) * exp(-t * 7.0)
		out[i] = out[i] * 0.3 + low * 2.2 * exp(-t * 11.0) + sin(TAU * 62.0 * t * (1.0 - t * 0.4)) * 1.3 * exp(-t * 10.0) + groan * 0.6 + sin(TAU * 1240.0 * t) * 0.12 * exp(-t * 9.0)
	return _soft(out, 1.6, 0.9)


## Something soft against something hard.
func _car_squash(length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		low += (rng.randf_range(-1, 1) - low) * 0.16
		var crunch := absf(sin(TAU * 23.0 * t + 3.0 * sin(TAU * 9.0 * t)))
		out[i] = sin(TAU * 74.0 * t * (1.0 - t)) * 1.2 * exp(-t * 16.0) + low * 1.8 * exp(-t * 13.0) * (0.4 + crunch)
	return _soft(out, 1.5, 0.85)


## Rounds off the peaks, which also makes it sound fuller.
func _soft(data: PackedFloat32Array, drive: float, peak: float) -> PackedFloat32Array:
	data = _normalize(data, 1.0)
	for i in data.size():
		data[i] = tanh(data[i] * drive * 1.4)
	return _normalize(data, peak)


func _normalize(data: PackedFloat32Array, peak: float) -> PackedFloat32Array:
	var m := 0.0001
	for v in data:
		m = maxf(m, absf(v))
	for i in data.size():
		data[i] = data[i] / m * peak
	return data


func _save(id: String, samples: PackedFloat32Array) -> void:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	wav.save_to_wav(ProjectSettings.globalize_path(OUT + id + ".wav"))
