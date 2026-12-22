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
	_save("weapon_switch", _mech(0.3, [0.05, 0.2], 900.0))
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
