## Pipe bombs and molotovs: a Throwable that knows what to do when its time comes.
class_name ThrownBomb

const BEEP := preload("res://assets/audio/generated/decoy_beep.wav")
const BOTTLE := preload("res://assets/audio/generated/bottle.wav")
const STONE := preload("res://assets/audio/generated/stone_hit.wav")
const GLASS := preload("res://assets/audio/generated/glass_break.wav")


static func throw(parent: Node, item: ItemData, from: Vector3, speed: Vector3) -> Throwable:
	var data := item.thrown
	var t := Throwable.launch(parent, ItemModel.mesh(item), from, speed, data.fuse)
	if data.kind == ThrownData.Kind.FIRE:
		t.landed.connect(func(at: Vector3, _normal: Vector3) -> void:
			AudioManager.play_3d(GLASS, at, 2.0, 0.08, 12.0, 70.0)
			FirePool.light(parent, at, data)
			t.queue_free(), CONNECT_ONE_SHOT)
		return t
	if data.kind == ThrownData.Kind.DECOY:
		t.landed.connect(func(at: Vector3, _normal: Vector3) -> void:
			AudioManager.play_3d(BOTTLE if item.id == &"bottle" else STONE, at, 1.0, 0.1, 10.0, 60.0)
			Events.noise_emitted.emit(at, data.lure, t)
			if item.id == &"bottle":
				t.queue_free(), CONNECT_ONE_SHOT)
		return t
	t.pulse_every = 0.55
	if data.lure > 0.0:
		t.pulsed.connect(func() -> void:
			AudioManager.play_3d(BEEP, t.global_position, 0.0, 0.0, 10.0, 60.0)
			Events.noise_emitted.emit(t.global_position, data.lure, t))
	t.expired.connect(func() -> void: Blast.explode(t, t.global_position, data.radius, data.damage))
	return t
