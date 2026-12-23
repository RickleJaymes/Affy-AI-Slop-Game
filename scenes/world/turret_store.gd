## Runs the turret shop: guns in the window, a price list at the counter, and the one on the
## pedestal that isn't for sale.
class_name TurretStore
extends Node3D

const PRICE := {&"scrap": 18, &"rifle_ammo": 30}
const VEIL := Color(0.86, 0.85, 0.82)


func _ready() -> void:
	for m: Node3D in get_tree().get_nodes_in_group("turret_display"):
		var gun := SentryModel.create()
		gun.transform = m.global_transform
		add_child(gun)
	var wife := get_tree().get_first_node_in_group("turret_wife") as Node3D
	if wife:
		_dress_wife(wife)
	var till := get_tree().get_first_node_in_group("turret_counter") as Node3D
	if till:
		var it := Interactable.create(Vector3(1.6, 0.9, 0.9), till.global_position + Vector3.UP * 0.5,
				"Buy an Auto Turret  ·  %d Scrap, %d Rifle Ammo" % [PRICE[&"scrap"], PRICE[&"rifle_ammo"]])
		it.hold_time = 0.6
		it.around_solid = true
		it.interacted.connect(buy)
		add_child(it)


func buy(player: Player) -> bool:
	for id: StringName in PRICE:
		if player.inventory.count(id) < PRICE[id]:
			Events.notice.emit("Not enough %s" % Items.get_item(id).display_name, Events.NOTICE_WARN)
			return false
	for id: StringName in PRICE:
		player.inventory.take(id, PRICE[id])
	var stack := Items.stack(&"turret")
	player.pick_up(stack)
	if stack.count > 0:
		Pickup.spawn(get_tree().get_first_node_in_group("structure_root") as Node3D, stack, player.global_position)
	AudioManager.play_2d(preload("res://assets/audio/generated/craft_done.wav"), -6.0)
	return true


## A veil, a bouquet and a warm light.
func _dress_wife(at: Node3D) -> void:
	var gun := SentryModel.create()
	gun.transform = at.global_transform
	add_child(gun)
	var head := gun.get_node("Head") as Node3D
	head.rotation = Vector3(-0.08, 0.25, 0)
	var k := MeshKit.new()
	k.lathe([Vector2(0.21, -0.02), Vector2(0.2, 0.08), Vector2(0.14, 0.17), Vector2(0.02, 0.2)], MeshKit.place(Vector3(0, 0.05, 0.05)), VEIL, 0.0, 0.9, 14)
	for i in 9:      # the veil falls down behind
		var x := (i - 4) * 0.05
		k.block(Vector3(0.056, 0.62, 0.012), MeshKit.place(Vector3(x, -0.16, 0.25 + absf(sin(i * 1.9)) * 0.03), Vector3(-0.16, 0, 0)), VEIL * (0.92 + 0.08 * (i % 2)), 0.0, 0.95, 0.004)
	for i in 8:      # flowers in the hair
		var a := TAU * i / 8.0
		k.block(Vector3(0.05, 0.05, 0.05), MeshKit.place(Vector3(cos(a) * 0.19, 0.1, 0.05 + sin(a) * 0.19), Vector3(a, a, 0.4)), [Color(0.7, 0.12, 0.2), Color(0.85, 0.75, 0.3), Color(0.8, 0.4, 0.5)][i % 3], 0.0, 0.8, 0.012)
	for x: float in [-0.06, 0.06]:      # lipstick
		k.rod(Vector3(x * 0.5, 0.02, -0.525), Vector3(x * 0.5, 0.02, -0.5), 0.02, Color(0.62, 0.02, 0.05), 0.0, 0.3, 10)
	k.instance(head)
	var glow := SpotLight3D.new()
	glow.position = at.global_position + Vector3(0, 2.6, 0) + at.global_basis * Vector3(0, 0, -1.0)
	glow.light_color = Color(1.0, 0.74, 0.62)
	glow.light_energy = 5.0
	glow.spot_range = 4.5
	glow.spot_angle = 34.0
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 35.0
	add_child(glow)
	glow.look_at(at.global_position + Vector3.UP * 0.6, Vector3.RIGHT)
