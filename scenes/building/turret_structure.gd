## A turret from the shop or the workbench: a sentry gun that stays, as long as somebody feeds it rifle ammo.
class_name TurretStructure
extends Structure

const AMMO := &"rifle_ammo"
const LOAD_SOUND := preload("res://assets/audio/generated/mag_in.wav")

var gun := SentryGun.new()


func _ready() -> void:
	gun.damage = data.turret_damage
	gun.reach = data.turret_reach
	gun.rounds = data.turret_rounds
	gun.time_left = INF
	gun.fixed = true
	super()
	model.visible = false          # the gun brings its own body
	add_child(gun)
	gun.fired.connect(func() -> void:
		if gun.rounds % 10 == 0:
			_update_options()
		if gun.rounds == 0:
			Events.notice.emit("A turret is out of ammo", Events.NOTICE_WARN))


func strengthen(role: PlayerRole) -> void:
	super(role)
	gun.damage = data.turret_damage * role.mult(&"turret_damage")


func reload(player: Player) -> void:
	var amount := mini(mini(data.turret_load, data.turret_rounds - gun.rounds), player.inventory.count(AMMO))
	if amount <= 0:
		Events.notice.emit("No rifle ammo to load" if gun.rounds < data.turret_rounds else "It is full", Events.NOTICE_WARN)
		return
	player.inventory.take(AMMO, amount)
	if Net.guest:
		Net.town.ask(self, &"load", amount)
	_load(amount)


func _load(amount: int) -> void:
	gun.rounds = mini(gun.rounds + amount, data.turret_rounds)
	AudioManager.play_3d(LOAD_SOUND, global_position, -2.0, 0.08, 5.0, 25.0)
	_update_options()


## A half empty gun isn't as good as new.
func dismantle(player: Player) -> void:
	if gun.rounds < data.turret_rounds * 0.5:
		health.health = minf(health.health, health.max_health * 0.85)
	super(player)


func _update_options() -> void:
	super()
	_interactable.prompt = "Load rifle ammo  (%d / %d)" % [gun.rounds, data.turret_rounds]
	_interactable.hold_time = 0.5
	if not _interactable.interacted.is_connected(reload):
		_interactable.interacted.connect(reload)


func save_state() -> Dictionary:
	return super().merged({"rounds": gun.rounds})


func load_state(s: Dictionary, role: PlayerRole) -> void:
	gun.rounds = s.rounds
	super(s, role)


func net_state() -> Dictionary:
	return super().merged({"rounds": gun.rounds if gun.rounds < 8 else snappedi(gun.rounds, 8)})


func show_state(s: Dictionary, live: bool) -> void:
	super(s, live)
	if absi(s.rounds - gun.rounds) > 12 or s.rounds < 8:      # it fires here as well, for show, and counts by itself
		gun.rounds = s.rounds
		_update_options()


func do_for_friend(what: StringName, amount: float) -> void:
	super(what, amount)
	if what == &"load":
		_load(int(amount))
