## Bottom-right weapon readout: name, rounds in magazine / reserve.
extends VBoxContainer

@onready var weapon_label: Label = $WeaponName
@onready var mag_label: Label = $Counts/Mag
@onready var reserve_label: Label = $Counts/Reserve

var _mag_size := 1


func _ready() -> void:
	Events.weapon_equipped.connect(_on_weapon_equipped)
	Events.ammo_changed.connect(_on_ammo_changed)


func _on_weapon_equipped(weapon: WeaponData) -> void:
	if weapon == null:
		weapon_label.text = "EMPTY HANDS"
		_on_ammo_changed(-1, -1)
		return
	weapon_label.text = weapon.display_name.to_upper()
	_mag_size = maxi(weapon.mag_size, 1)
	# Little pop so switching is readable at a glance.
	pivot_offset = size
	scale = Vector2(1.12, 1.12)
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.2)


func _on_ammo_changed(in_mag: int, reserve: int) -> void:
	var melee := in_mag < 0
	mag_label.text = "—" if melee else str(in_mag)
	reserve_label.text = "" if melee else "/ %d" % reserve
	var low := not melee and in_mag <= int(_mag_size * 0.25)
	mag_label.modulate = Color(1, 0.4, 0.3) if low else Color.WHITE
