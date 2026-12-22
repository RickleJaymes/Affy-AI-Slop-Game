## Big Bunny Bar: rabbits on the floor, coffee on the counter, and a camera on every wall.
## The town map says where (markers cafe_room, cafe_coffee, cctv).
class_name BunnyCafe
extends Node3D

const COFFEE := preload("res://resources/shops/coffee.tres")
const BREW := 20.0             ## seconds until the next cup
const COUNT := 14

var bunnies: Array[Bunny] = []
var coffee: Interactable
var _brewing := 0.0


func _ready() -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	for m: Node3D in get_tree().get_nodes_in_group("cctv"):
		var cam := WatchCamera.new()
		cam.player = player
		add_child(cam)
		cam.global_transform = m.global_transform
		cam.scale = Vector3.ONE * 1.5
	var room := get_tree().get_first_node_in_group("cafe_room") as Node3D
	if room:
		var size: Vector2 = room.get_meta("size")
		var floor_ := Node3D.new()
		add_child(floor_)
		floor_.global_transform = room.global_transform
		_let_in.call_deferred(floor_, Rect2(-size * 0.5, size), player)
	var machine := get_tree().get_first_node_in_group("cafe_coffee") as Node3D
	if machine:
		coffee = Interactable.create(Vector3(0.7, 0.6, 0.7), machine.global_position + Vector3.UP * 0.25, "Drink a coffee")
		coffee.interacted.connect(_serve)
		add_child(coffee)


## Spread over the free floor; the walls exist only once physics has started.
func _let_in(floor_: Node3D, room: Rect2, player: Player) -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.24
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = Layers.WORLD
	for attempt in 200:
		if bunnies.size() >= COUNT:
			return
		var at := Vector3(randf_range(room.position.x, room.end.x), 0, randf_range(room.position.y, room.end.y))
		q.transform = Transform3D(Basis.IDENTITY, floor_.global_transform * at + Vector3.UP * 0.32)
		if not space.intersect_shape(q, 1).is_empty() or bunnies.any(func(b: Bunny) -> bool: return b.position.distance_to(at) < 0.55):
			continue
		var bunny := Bunny.create(bunnies.size(), room)
		bunny.player = player
		bunny.position = at
		bunny.rotation.y = randf() * TAU
		floor_.add_child(bunny)
		bunnies.append(bunny)


func _physics_process(delta: float) -> void:
	if _brewing > 0.0:
		_brewing -= delta
		if _brewing <= 0.0:
			coffee.prompt = "Drink a coffee"


func _serve(player: Player) -> void:
	if _brewing > 0.0:
		Events.notice.emit("The next cup is still brewing", Events.NOTICE_INFO)
		return
	_brewing = BREW
	coffee.prompt = "Coffee is brewing"
	player.item_use.serve(COFFEE)
