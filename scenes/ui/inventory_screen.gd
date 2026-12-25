## Inventory screen: backpack and quick-use bar, plus the open container on the right.
## The game keeps running behind it; only the player's controls are off.
class_name InventoryScreen
extends CanvasLayer

const SLOT := 78.0
const COLUMNS := 8

@onready var root_control: Control = $Root
@onready var weight_label: Label = %WeightLabel
@onready var weight_bar: ProgressBar = %WeightBar
@onready var bag_grid: GridContainer = %BagGrid
@onready var hotbar_grid: GridContainer = %HotbarGrid
@onready var item_name: Label = %ItemName
@onready var item_text: Label = %ItemText
@onready var use_button: Button = %UseButton
@onready var drop_button: Button = %DropButton
@onready var crafting_panel: CraftingPanel = %CraftingPanel
@onready var container_panel: PanelContainer = %ContainerPanel
@onready var container_title: Label = %ContainerTitle
@onready var container_grid: GridContainer = %ContainerGrid
@onready var take_all_button: Button = %TakeAllButton
@onready var store_button: Button = %StoreButton
@onready var sort_button: Button = %SortButton

var container: LootContainer
var _player: Player
var _selected: ItemSlot
var _emptying := false           # took everything, and waits for the host to hand it over


func _ready() -> void:
	root_control.visible = false
	Events.container_opened.connect(func(c: LootContainer) -> void: open(c))
	Events.player_died.connect(close)
	Events.pause_toggled.connect(func(paused: bool) -> void:
		if paused:
			close())
	use_button.pressed.connect(func() -> void: _activate(_selected))
	drop_button.pressed.connect(func() -> void: _drop(_selected, -1))
	take_all_button.pressed.connect(take_all)
	store_button.pressed.connect(func() -> void:
		if container and _player.inventory.store_alike(container.inventory) == 0:
			Events.notice.emit("Nothing in your bag that is in here too", Events.NOTICE_INFO))
	sort_button.pressed.connect(func() -> void:
		_select(null)
		_player.inventory.tidy())
	# Anything dragged off the panels lands on the ground.
	$Root/Dim.set_drag_forwarding(Callable(),
			func(_pos: Vector2, data: Variant) -> bool: return data is Dictionary and data.has("slot"),
			func(_pos: Vector2, data: Variant) -> void: _drop(data.slot, data.amount))


func is_open() -> bool:
	return root_control.visible


func open(p_container: LootContainer = null) -> void:
	if is_open() or not GameState.running:
		return
	if _player == null:
		_connect_player()
	if _player.menu_open:
		return   # another screen is up
	container = p_container
	_emptying = false
	container_panel.visible = container != null
	crafting_panel.visible = container == null
	if container:
		if not container.tree_exiting.is_connected(close):
			container.tree_exiting.connect(close)         # a chest may get smashed
		take_all_button.text = "Take all" if container.home else "Take all  [E]"
		container_title.text = container.data.display_name.to_upper()
		_fill(container_grid, container.inventory, 0, container.inventory.slots.size())
		if not container.inventory.changed.is_connected(_close_if_emptied):
			container.inventory.changed.connect(_close_if_emptied)
	_player.menu_open = true
	root_control.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_select(null)
	_refresh()
	crafting_panel.refresh()


func close() -> void:
	if not is_open():
		return
	root_control.visible = false
	_player.menu_open = false
	if container:
		container.inventory.changed.disconnect(_close_if_emptied)
		container.tree_exiting.disconnect(close)
		container.close()
		container = null
	if not App.is_frozen(get_tree()):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Moves everything that fits out of the container; closes it when nothing is left.
func take_all() -> void:
	if container == null:
		return
	_emptying = true
	for i in container.inventory.slots.size():
		_take(container.inventory, i)
	_close_if_emptied()


func _close_if_emptied() -> void:
	if _emptying and container and container.inventory.is_empty():
		close.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory") and not is_open() and not App.is_frozen(get_tree()):
		open()
		get_viewport().set_input_as_handled()


## Runs before the GUI, so Tab closes the screen instead of moving keyboard focus.
func _input(event: InputEvent) -> void:
	if not is_open():
		return
	if event.is_action_pressed("inventory") or event.is_action_pressed("pause"):
		close()
	elif event.is_action_pressed("interact") and container:
		if container.home:           # nobody wants to empty their own chest by closing it
			close()
		else:
			take_all()
	else:
		return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- building

func _connect_player() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	var inv := _player.inventory
	_fill(hotbar_grid, inv, 0, inv.hotbar_size)
	_fill(bag_grid, inv, inv.hotbar_size, inv.slots.size())
	inv.changed.connect(_refresh)
	crafting_panel.setup(_player)


func _fill(grid: GridContainer, inv: Inventory, from: int, to: int) -> void:
	grid.columns = COLUMNS
	if grid == container_grid:
		grid.columns = 6 if to - from > 6 else 3
	for old in grid.get_children():
		grid.remove_child(old)
		old.queue_free()
	for i in range(from, to):
		var is_key := inv == _player.inventory and i < inv.hotbar_size
		var slot := ItemSlot.new().setup(inv, i, SLOT, str(i + 1) if is_key else "")
		slot.pressed.connect(_on_slot_pressed)
		grid.add_child(slot)


func _refresh() -> void:
	if not is_open():
		return
	var inv := _player.inventory
	var w := inv.total_weight()
	weight_label.text = "%.1f / %.0f kg" % [w, inv.max_weight]
	weight_bar.max_value = inv.max_weight
	weight_bar.value = w
	weight_bar.modulate = Color(1.0, 0.55, 0.4) if w > inv.max_weight * 0.9 else Color.WHITE
	_show_details()


# ---------------------------------------------------------------- actions

func _on_slot_pressed(slot: ItemSlot, button: MouseButton, double: bool) -> void:
	_select(slot)
	if button == MOUSE_BUTTON_RIGHT or (button == MOUSE_BUTTON_LEFT and double):
		if container:
			_transfer(slot)
		else:
			_activate(slot)
	elif button == MOUSE_BUTTON_LEFT and Input.is_key_pressed(KEY_SHIFT):
		if container:
			_transfer(slot)
		else:
			_player.inventory.hop(slot.index)


## Swaps a stack between the player and the open container.
func _transfer(slot: ItemSlot) -> void:
	if slot.inventory == _player.inventory:
		slot.inventory.transfer(slot.index, container.inventory)
	else:
		_take(slot.inventory, slot.index)


func _take(from: Inventory, index: int) -> void:
	if from.slots[index] == null:
		return
	var stack := from.slots[index]
	if from.keeper:
		if not Net.loot.move(from, index, _player.inventory, -1, -1):
			_player.pick_up(ItemStack.from_state(stack.save_state()))        # says what is wrong
		return
	if _player.pick_up(stack) > 0:
		if stack.count <= 0:
			from.remove_at(index)
		else:
			from.changed.emit()


func _activate(slot: ItemSlot) -> void:
	if slot == null or slot.stack() == null or slot.inventory != _player.inventory:
		return
	var inv := _player.inventory
	# Weapons are only usable from the quick bar, so bring it there first.
	if slot.stack().item.is_weapon() and slot.index >= inv.hotbar_size:
		var free := inv.slots.slice(0, inv.hotbar_size).find(null)
		var target := free if free >= 0 else maxi(_player.weapons.active_slot, 0)
		inv.move_to(slot.index, inv, target)
		_player.item_use.activate_slot(target)
	else:
		var is_kit := slot.stack().item.is_structure()
		_player.item_use.activate_slot(slot.index)
		if is_kit:
			close()   # straight into build mode


func _drop(slot: ItemSlot, amount: int) -> void:
	if slot == null or slot.stack() == null:
		return
	if slot.inventory == _player.inventory:
		_player.drop_slot(slot.index, amount)
	else:
		Events.notice.emit("Take it first", Events.NOTICE_WARN)


func _select(slot: ItemSlot) -> void:
	if is_instance_valid(_selected):
		_selected.highlighted = false
	_selected = slot
	if slot:
		slot.highlighted = true
	_show_details()


func _show_details() -> void:
	var s := _selected.stack() if is_instance_valid(_selected) else null
	var mine := s != null and _selected.inventory == _player.inventory
	use_button.disabled = not mine or not s.item.is_usable()
	use_button.text = "Use"
	if s and s.item.is_weapon():
		use_button.text = "Equip"
	elif s and s.item.is_structure():
		use_button.text = "Build"
	drop_button.disabled = not mine
	if s == null:
		item_name.text = "Nothing selected"
		item_text.text = "Click an item to inspect it."
		return
	item_name.text = s.item.display_name
	var effect := s.item.effect_text()
	item_text.text = "%s\n%.1f kg%s" % [s.item.description, s.weight(), "  ·  " + effect if effect else ""]
