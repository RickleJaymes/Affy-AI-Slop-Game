## Searchable container. Contents are rolled from its loot table the first time it is opened,
## and may be rolled again after a wave (see LootDirector). Look and size come from ContainerData.
## The origin sits on the floor and the front faces +Z.
class_name LootContainer
extends StaticBody3D

const DOOR := 0.045      ## door thickness
const FRIEND_SHARE := 0.6      ## chance of another helping for every friend in the game
const AGAIN := 0.4             ## of the noise, when it has been searched before
const LOUD := 6.5               ## metres from which on it says so
const TRIES := 12              ## rolls until a second look has found something
const OPEN_SOUND := preload("res://assets/audio/generated/container_open.wav")

@export var data: ContainerData
@export var loot: LootTable            ## what the shop it stands in sells; empty = the usual for its kind

var inventory: Inventory
var searched := false
var picked_over := false               ## somebody has gone through it a second time
var visitors := 0                      ## host: friends who are looking into it
var home: Structure                    ## the chest it belongs to, if a player built it: never filled or restocked

var _interactable: Interactable
var _hinge: Node3D
var _is_open := false
var _heard := true

static var _meshes := {}      # ContainerData -> [body, moving part]


func _ready() -> void:
	collision_layer = Layers.WORLD
	collision_mask = 0
	set_meta(&"surface", data.surface)
	add_to_group("loot_container" if home == null else "chest_box")
	if home:
		collision_layer = 0                  # the structure around it is what gets hit
		searched = true
	inventory = Inventory.new(data.slots)
	inventory.changed.connect(_update_prompt)
	inventory.changed.connect(func() -> void: Net.loot.touched(self))
	if Net.guest:
		inventory.keeper = self
	_build()
	if has_meta("indoors"):
		for mesh: VisualInstance3D in find_children("*", "VisualInstance3D", true, false):
			mesh.layers = Graphics.INDOORS
	if home:
		return
	_interactable = Interactable.create(data.size + Vector3.ONE * 0.15, Vector3.UP * data.size.y * 0.5, "", self)
	_interactable.interacted.connect(open_for)
	_interactable.focus_changed.connect(func(on: bool) -> void:
		if on:
			_update_prompt())
	add_child(_interactable)
	_update_prompt()


## Called when the player leaves the container screen.
func close() -> void:
	_is_open = false
	if Net.guest:
		Net.loot.close()
	swing(false)


## Fills an already searched, emptied container again. Leaves anything the player stored alone.
func try_restock() -> bool:
	if not searched or _is_open or visitors > 0 or not inventory.is_empty() or randf() > data.restock_chance:
		return false
	searched = false
	picked_over = false
	_update_prompt()
	Net.loot.touched(self)
	return true


func open_for(player: Player) -> void:
	make_noise(player)
	if Net.guest:
		Net.loot.open(self)
		return
	if not searched:
		fill(player)
		Events.container_searched.emit()
	look_inside()


## Rolls what is in it, once. With friends there is more in everything, since it has to do for all of them.
func fill(player: Player) -> void:
	if searched:
		return
	searched = true
	var luck := player.role.bonus(&"loot_luck")
	var found := _table().roll(luck) + _role_finds(player.role)
	for i in Net.headcount() - 1:
		if randf() < FRIEND_SHARE:
			found += _table().roll(luck)
	_put_in(found, player)


## Somebody goes through it once more, and there is always something.
func look_again(player: Player) -> void:
	if not searched or picked_over:
		return
	picked_over = true
	var found: Array[ItemStack] = []
	for i in TRIES:
		found = _table().roll(player.role.bonus(&"loot_luck"))
		if not found.is_empty():
			break
	_put_in(found, player)


func _put_in(found: Array[ItemStack], player: Player) -> void:
	var had_gun := false
	for stack in found:
		AmmoLuck.fit(stack, player, 0.0 if had_gun else AmmoLuck.CHANCE)
		had_gun = stack.item.is_weapon()        # what follows a gun is made for it
		if stack.item.max_stack > 1:
			stack.count = roundi(stack.count * player.role.mult(&"haul"))
		inventory.add(stack)
	_update_prompt()
	Net.loot.touched(self)


## Guest: the host's word on what is in it.
func show_contents(p_searched: bool, items: Array, p_picked_over := false) -> void:
	searched = p_searched
	picked_over = p_picked_over
	inventory.load_state(items)


func look_inside() -> void:
	_is_open = true
	_update_prompt()
	swing(true)
	AudioManager.play_3d(OPEN_SOUND, global_position, -4.0 if _heard else -20.0, 0.08, 5.0, 30.0)
	Events.container_opened.emit(self)


## A lid, a lock, a rusty hinge: whoever is near hears it. Some people have the hands for it.
func make_noise(player: Player) -> void:
	var radius := _heard_at(player)
	_heard = player.role.mult(&"open_noise") > 0.0
	if radius > 0.8 and home == null:
		Events.noise_emitted.emit(global_position, radius, player)


func _heard_at(player: Player) -> float:
	return data.open_noise * (AGAIN if searched else 1.0) * player.role.mult(&"noise") * player.role.mult(&"open_noise")


## May hold a gun or parts of one.
func is_promising() -> bool:
	return _table().gun_chance > 0.0 or _table().parts_chance > 0.0


func _table() -> LootTable:
	return loot if loot else data.loot


## What some people find on top of the usual loot.
func _role_finds(role: PlayerRole) -> Array[ItemStack]:
	var extra: Array[ItemStack] = []
	if randf() < role.bonus(&"loot_chance"):
		extra = _table().roll(role.bonus(&"loot_luck"))
	if role.bonus(&"salvage") > 0.0:
		extra.append(Items.stack(&"scrap", randi_range(4, 8)))
		extra.append(Items.stack(&"wood", randi_range(3, 6)))
	return extra


func _update_prompt() -> void:
	if _interactable == null:
		return
	_interactable.hold_time = 0.0 if searched else data.search_time
	if not searched:
		var me := Party.me(get_tree())
		_interactable.prompt = "Search " + data.display_name + ("  ·  loud" if me and _heard_at(me) >= LOUD else "")
	else:
		_interactable.prompt = "Open %s%s" % [data.display_name, " (empty)" if inventory.is_empty() else ""]


## The lid or door, which stays open as long as anybody needs it.
func swing(open: bool) -> void:
	open = open or _is_open or visitors > 0
	var angle := (-1.25 if data.top_lid else -1.9) if open else 0.0
	var axis := "rotation:x" if data.top_lid else "rotation:y"
	create_tween().tween_property(_hinge, axis, angle, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- saving

## Where it stands, which is how a save finds it again.
func place() -> Vector3i:
	return Vector3i((global_position * 10.0).round())


func save_state(world: Node) -> Dictionary:
	var s := {"place": place(), "items": inventory.save_state(), "picked_over": picked_over}
	if not world.is_ancestor_of(self):         # came down by parachute
		s.dropped = data.resource_path
		s.at = global_transform
		s.crate = get_meta(&"crate", "")
	return s


func load_state(s: Dictionary) -> void:
	searched = true
	picked_over = s.get("picked_over", false)
	inventory.load_state(s.items)


# ---------------------------------------------------------------- looks

func _build() -> void:
	var s := data.size
	var shape := BoxShape3D.new()
	shape.size = s
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = s.y * 0.5
	add_child(cs)
	var looks := looks_of(data)
	_hinge = Node3D.new()
	_hinge.position = hinge_of(data)
	add_child(_hinge)
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = looks[i]
		mi.visibility_range_end = 75.0
		(self if i == 0 else _hinge).add_child(mi)
	if data.stencil != "":
		_paint_stencil()


func _paint_stencil() -> void:
	var t := Label3D.new()
	t.text = data.stencil
	t.font_size = 64
	t.pixel_size = 0.0042
	t.modulate = Color(0.78, 0.72, 0.5)
	t.outline_size = 0
	t.shaded = true
	t.double_sided = false
	t.visibility_range_end = 25.0
	t.position = Vector3(0, (data.size.y - _lid_height()) * 0.48, data.size.z * 0.5 + 0.006)
	add_child(t)


## Body and moving part of a kind of container, and where the second one goes. Also for the building ghost.
static func looks_of(kind: ContainerData) -> Array:
	if not _meshes.has(kind):
		var maker := LootContainer.new()
		maker.data = kind
		_meshes[kind] = maker._make_meshes()
		maker.free()
	return _meshes[kind]


static func hinge_of(kind: ContainerData) -> Vector3:
	var s := kind.size
	return Vector3(0, s.y - minf(s.y * 0.22, 0.16), -s.z * 0.5) if kind.top_lid else Vector3(-s.x * 0.5, 0, s.z * 0.5 - DOOR)


func _lid_height() -> float:
	return minf(data.size.y * 0.22, 0.16)


## Body and moving part, shared by all containers of this kind.
func _make_meshes() -> Array[ArrayMesh]:
	var s := data.size
	var body := MeshKit.new()
	var lid := MeshKit.new()
	var wooden := data.surface == &"wood" and data.top_lid
	var paint := data.color
	var trim := data.accent
	var rough := 0.45 if data.metallic > 0.0 else 0.6
	var black := Color(0.03, 0.03, 0.03)
	if data.banded:
		_chest(body, lid)
	elif wooden:
		_crate(body, lid)
	elif data.top_lid:
		var lid_h := _lid_height()
		var low := s.y - lid_h
		body.block(Vector3(s.x, low, s.z), MeshKit.place(Vector3(0, low * 0.5, 0)), paint, data.metallic, rough, 0.02)
		body.block(Vector3(s.x - 0.06, 0.012, s.z - 0.06), MeshKit.place(Vector3(0, low + 0.002, 0)), black, 0.0, 0.95, 0.002)
		body.block(Vector3(s.x + 0.015, 0.02, s.z + 0.015), MeshKit.place(Vector3(0, low - 0.03, 0)), trim, data.metallic, rough, 0.004)
		lid.block(Vector3(s.x + 0.02, lid_h, s.z + 0.02), MeshKit.place(Vector3(0, lid_h * 0.5 + 0.004, s.z * 0.5)), paint.lightened(0.06), data.metallic, rough, 0.025)
		for x: float in [-0.3, 0.3]:   # latches
			lid.block(Vector3(0.05, 0.07, 0.018), MeshKit.place(Vector3(x * s.x, 0.02, s.z + 0.016)), Color(0.6, 0.61, 0.63), 0.9, 0.35, 0.005)
		lid.rod(Vector3(-s.x * 0.16, lid_h + 0.035, s.z * 0.5), Vector3(s.x * 0.16, lid_h + 0.035, s.z * 0.5), 0.014, trim, 0.4, 0.5)
		for x: float in [-0.16, 0.16]:
			lid.rod(Vector3(x * s.x, lid_h, s.z * 0.5), Vector3(x * s.x, lid_h + 0.036, s.z * 0.5), 0.012, trim, 0.4, 0.5)
	else:
		_cupboard(body, lid, paint, trim, rough, black)
	return [body.commit(), lid.commit()]


## Slatted wooden crate with battens on the corners and stencil-coloured lid.
func _crate(body: MeshKit, lid: MeshKit) -> void:
	var s := data.size
	var lid_h := 0.05
	var low := s.y - _lid_height()
	var wood := Color(1.75, 1.6, 1.3)
	var rows := maxi(3, roundi(low / 0.17))
	var h := low / rows
	for i in rows:
		var y := h * (i + 0.5)
		for side: float in [-1.0, 1.0]:
			body.board(Vector3(s.x - 0.03, h - 0.012, 0.025), MeshKit.place(Vector3(0, y, side * (s.z * 0.5 - 0.03))), wood * (0.8 + 0.1 * ((i * 2 + int(side)) % 3)))
			body.board(Vector3(0.025, h - 0.012, s.z - 0.06), MeshKit.place(Vector3(side * (s.x * 0.5 - 0.03), y, 0)), wood * (0.75 + 0.1 * (i % 3)))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			body.board(Vector3(0.09, low, 0.03), MeshKit.place(Vector3(x * (s.x * 0.5 - 0.045), low * 0.5, z * (s.z * 0.5 - 0.012))), wood)
			body.sheet(Vector3(0.1, 0.07, 0.012), MeshKit.place(Vector3(x * (s.x * 0.5 - 0.045), 0.05, z * (s.z * 0.5 + 0.004))), Color(0.5, 0.5, 0.52))
	body.block(Vector3(s.x - 0.07, 0.01, s.z - 0.07), MeshKit.place(Vector3(0, low - 0.05, 0)), Color(0.03, 0.025, 0.02), 0.0, 0.95, 0.002)
	for i in 4:
		lid.board(Vector3(s.x + 0.02, lid_h * 0.5, s.z / 4 - 0.008), MeshKit.place(Vector3(0, lid_h * 0.5, s.z * (i + 0.5) / 4)), wood * (0.85 + 0.08 * (i % 3)))
	for x: float in [-0.36, 0.36]:
		lid.board(Vector3(0.09, lid_h * 0.5, s.z), MeshKit.place(Vector3(x * s.x, lid_h, s.z * 0.5)), wood * 0.8)


## The one players build: planks held by iron bands, with rope handles and a hasp.
func _chest(body: MeshKit, lid: MeshKit) -> void:
	var s := data.size
	var lid_h := _lid_height()
	var low := s.y - lid_h
	var wood := data.color
	var iron := data.accent
	var rows := 3
	var h := (low - 0.05) / rows
	for i in rows:
		var y := 0.05 + h * (i + 0.5)
		for side: float in [-1.0, 1.0]:
			body.board(Vector3(s.x - 0.02, h - 0.008, 0.035), MeshKit.place(Vector3(0, y, side * (s.z * 0.5 - 0.025))), wood * (0.8 + 0.12 * ((i * 2 + int(side)) % 3)))
			body.board(Vector3(0.035, h - 0.008, s.z - 0.07), MeshKit.place(Vector3(side * (s.x * 0.5 - 0.025), y, 0)), wood * (0.78 + 0.1 * (i % 3)))
	for x: float in [-1.0, 1.0]:
		body.board(Vector3(0.12, 0.05, s.z - 0.04), MeshKit.place(Vector3(x * s.x * 0.36, 0.025, 0)), wood * 0.6)
	body.block(Vector3(s.x - 0.08, 0.01, s.z - 0.08), MeshKit.place(Vector3(0, low - 0.04, 0)), Color(0.03, 0.025, 0.02), 0.0, 0.95, 0.002)
	for x: float in [-0.36, 0.36]:           # bands, over the lid as well
		for side: float in [-1.0, 1.0]:
			body.block(Vector3(0.06, low - 0.04, 0.012), MeshKit.place(Vector3(x * s.x, low * 0.5 + 0.02, side * (s.z * 0.5 - 0.002))), iron, 0.8, 0.5, 0.003)
			lid.block(Vector3(0.06, lid_h, 0.012), MeshKit.place(Vector3(x * s.x, lid_h * 0.5, s.z * 0.5 + side * (s.z * 0.5 + 0.008))), iron, 0.8, 0.5, 0.003)
			for y: float in [0.1, low - 0.06]:
				body.block(Vector3(0.022, 0.022, 0.012), MeshKit.place(Vector3(x * s.x, y, side * (s.z * 0.5 + 0.006))), iron * 1.5, 0.9, 0.4, 0.004)
		lid.block(Vector3(0.06, 0.012, s.z + 0.02), MeshKit.place(Vector3(x * s.x, lid_h + 0.006, s.z * 0.5)), iron, 0.8, 0.5, 0.003)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			body.block(Vector3(0.07, low - 0.04, 0.07), MeshKit.place(Vector3(x * (s.x * 0.5 - 0.03), low * 0.5 + 0.02, z * (s.z * 0.5 - 0.03))), iron * 0.85, 0.75, 0.55, 0.006)
		body.rod(Vector3(x * (s.x * 0.5 + 0.03), low * 0.6, -0.11), Vector3(x * (s.x * 0.5 + 0.03), low * 0.6, 0.11), 0.014, Color(0.42, 0.34, 0.2), 0.0, 0.95)
		for z: float in [-0.11, 0.11]:
			body.rod(Vector3(x * (s.x * 0.5 - 0.02), low * 0.68, z), Vector3(x * (s.x * 0.5 + 0.03), low * 0.6, z), 0.014, Color(0.42, 0.34, 0.2), 0.0, 0.95)
	for i in 4:
		lid.board(Vector3(s.x, 0.04, s.z / 4 - 0.006), MeshKit.place(Vector3(0, lid_h - 0.02, s.z * (i + 0.5) / 4)), wood * (0.88 + 0.08 * (i % 3)))
	for z: float in [0.018, s.z - 0.018]:
		lid.board(Vector3(s.x, lid_h - 0.045, 0.035), MeshKit.place(Vector3(0, (lid_h - 0.045) * 0.5 + 0.003, z)), wood * 0.85)
	for x: float in [-1.0, 1.0]:
		lid.board(Vector3(0.035, lid_h - 0.045, s.z - 0.07), MeshKit.place(Vector3(x * (s.x * 0.5 - 0.018), (lid_h - 0.045) * 0.5 + 0.003, s.z * 0.5)), wood * 0.82)
	lid.block(Vector3(0.09, 0.15, 0.014), MeshKit.place(Vector3(0, 0.02, s.z + 0.012)), iron, 0.85, 0.45, 0.004)
	body.block(Vector3(0.075, 0.09, 0.035), MeshKit.place(Vector3(0, low - 0.12, s.z * 0.5 + 0.018)), Color(0.55, 0.42, 0.14), 0.85, 0.4, 0.01)


## Fridge, locker, cabinet, medicine box: a carcass with shelves behind a door.
func _cupboard(body: MeshKit, door: MeshKit, paint: Color, trim: Color, rough: float, black: Color) -> void:
	var s := data.size
	var t := 0.03
	var deep := s.z - DOOR
	body.block(Vector3(s.x, s.y, t), MeshKit.place(Vector3(0, s.y * 0.5, -s.z * 0.5 + t * 0.5)), paint, data.metallic, rough, 0.008)
	for x: float in [-1.0, 1.0]:
		body.block(Vector3(t, s.y, deep), MeshKit.place(Vector3(x * (s.x - t) * 0.5, s.y * 0.5, -DOOR * 0.5)), paint, data.metallic, rough, 0.008)
	for y: float in [t * 0.5, s.y - t * 0.5]:
		body.block(Vector3(s.x, t, deep), MeshKit.place(Vector3(0, y, -DOOR * 0.5)), paint, data.metallic, rough, 0.008)
	body.block(Vector3(s.x - t * 2, s.y - t * 2, 0.01), MeshKit.place(Vector3(0, s.y * 0.5, -s.z * 0.5 + t + 0.006)), black.lerp(paint, 0.25), 0.0, 0.9, 0.001)
	var shelves := maxi(1, floori(s.y / 0.45))
	for i in range(1, shelves + 1):
		body.block(Vector3(s.x - t * 2, 0.015, deep - t), MeshKit.place(Vector3(0, s.y * i / (shelves + 1.0), -DOOR * 0.5)), trim, data.metallic, rough, 0.003)
	var c := Vector3(s.x * 0.5, s.y * 0.5, DOOR * 0.5 + 0.004)
	door.block(Vector3(s.x - 0.008, s.y - 0.01, DOOR), MeshKit.place(c), paint.lightened(0.05), data.metallic, rough, 0.012)
	if data.surface == &"wood" or s.y < 0.9:
		door.block(Vector3(s.x - 0.16, s.y - 0.16, 0.012), MeshKit.place(c + Vector3(0, 0, DOOR * 0.5)), paint.darkened(0.12), data.metallic, rough, 0.005)
	else:
		for i in 4:   # vent slots
			door.block(Vector3(s.x * 0.45, 0.012, 0.006), MeshKit.place(Vector3(s.x * 0.5, s.y * 0.9 - i * 0.035, DOOR + 0.006)), black, 0.0, 0.9, 0.002)
	var grip := minf(s.y * 0.22, 0.32)
	var x := s.x * 0.9
	var mid := s.y * 0.56
	door.rod(Vector3(x, mid - grip * 0.5, DOOR + 0.035), Vector3(x, mid + grip * 0.5, DOOR + 0.035), 0.01, Color(0.62, 0.62, 0.64), 0.9, 0.3)
	for y: float in [-0.45, 0.45]:
		door.rod(Vector3(x, mid + grip * y, DOOR), Vector3(x, mid + grip * y, DOOR + 0.035), 0.008, Color(0.62, 0.62, 0.64), 0.9, 0.3)
