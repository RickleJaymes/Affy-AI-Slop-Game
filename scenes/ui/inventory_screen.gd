## Inventory screen: backpack and quick-use bar, plus the open container on the right.
## Without a container there are two pages instead: crafting and health. Always fits the window.
## The game keeps running behind it; only the player's controls are off.
class_name InventoryScreen
extends CanvasLayer

const SLOT := 78.0
const COLUMNS := 8
const MARGIN := 24.0                  ## stays free around it, however small the window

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
var health_panel := HealthPanel.new()
var on_health := false                ## which page is up
var _pages := HBoxContainer.new()
var _tabs: Array[Button] = []
var _player: Player
var _selected: ItemSlot
var _under_mouse: ItemSlot
var _drop_one := Button.new()
var _emptying := false           # took everything, and waits for the host to hand it over


func _ready() -> void:
	root_control.visible = false
	_build_pages()
	$Root/Center.resized.connect(_fit)
	$Root/Center/Row.minimum_size_changed.connect(_fit)
	Events.container_opened.connect(func(c: LootContainer) -> void: open(c))
	Events.player_died.connect(close)
	Events.pause_toggled.connect(func(paused: bool) -> void:
		if paused:
			close())
	use_button.pressed.connect(func() -> void: _activate(_selected))
	drop_button.pressed.connect(func() -> void: _drop(_selected, -1))
	_drop_one.text = "Drop one"
	_drop_one.focus_mode = Control.FOCUS_NONE
	_drop_one.add_theme_font_size_override("font_size", 16)
	_drop_one.pressed.connect(func() -> void: _drop(_selected, 1))
	drop_button.get_parent().add_child(_drop_one)
	_name_keys()
	Controls.changed.connect(_name_keys)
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


func _name_keys() -> void:
	var first := Controls.key_name(&"hotbar_1")
	var last := Controls.key_name(&"hotbar_8")
	var drop := Controls.key_name(&"throw")
	($Root/Center/Row/BagPanel/Box/HotbarTitle as Label).text = "QUICK USE  (keys %s-%s)" % [first, last]
	($Root/Center/Row/BagPanel/Box/Help as Label).text = ("Right-click: use or move  ·  Shift+click: to or from the quick bar  ·  Ctrl+drag: half a stack\n"
			+ "Mouse over an item:  %s-%s puts it on that key  ·  %s drops it, Shift+%s just one") % [first, last, drop, drop]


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
	_pages.visible = container == null
	if container == null:
		show_page(on_health)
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
	elif not _on_item_key(event):
		return
	get_viewport().set_input_as_handled()


## Keys that do something with the item under the mouse. True if this was one.
func _on_item_key(event: InputEvent) -> bool:
	if not is_instance_valid(_under_mouse) or _under_mouse.stack() == null or event.is_echo():
		return false
	if event.is_action_pressed("throw"):
		_drop(_under_mouse, 1 if Input.is_key_pressed(KEY_SHIFT) else -1)
		return true
	for i in _player.inventory.hotbar_size:
		if event.is_action_pressed("hotbar_%d" % (i + 1)):
			var mine := _under_mouse.inventory == _player.inventory
			if not (mine and _under_mouse.index == i) and not _under_mouse.inventory.move_to(_under_mouse.index, _player.inventory, i):
				Events.notice.emit("That doesn't fit", Events.NOTICE_WARN)
			return true
	return false


# ---------------------------------------------------------------- building

func _connect_player() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	var inv := _player.inventory
	_fill(hotbar_grid, inv, 0, inv.hotbar_size)
	_fill(bag_grid, inv, inv.hotbar_size, inv.slots.size())
	inv.changed.connect(_refresh)
	crafting_panel.setup(_player)
	health_panel.setup(_player)
	health_panel.visible = false


## Crafting and health share the place on the right, with a tab for each on top.
func _build_pages() -> void:
	var row := $Root/Center/Row as HBoxContainer
	($Root/Center/Row/BagPanel as Control).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var side := VBoxContainer.new()
	side.name = "Side"
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_theme_constant_override("separation", 8)
	row.add_child(side)
	_pages.add_theme_constant_override("separation", 8)
	side.add_child(_pages)
	for i in 2:
		var tab := Button.new()
		tab.toggle_mode = true
		tab.focus_mode = Control.FOCUS_NONE
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size.y = 42
		tab.add_theme_font_size_override("font_size", 20)
		tab.pressed.connect(func() -> void: show_page(i == 1))
		_pages.add_child(tab)
		_tabs.append(tab)
	crafting_panel.reparent(side, false)
	side.add_child(health_panel)


func show_page(health: bool) -> void:
	on_health = health
	crafting_panel.visible = container == null and not health
	health_panel.visible = container == null and health
	_tabs[0].set_pressed_no_signal(not health)
	_tabs[1].set_pressed_no_signal(health)
	_name_tabs()
	crafting_panel.refresh()


func _name_tabs() -> void:
	_tabs[0].text = "CRAFTING"
	_tabs[1].text = "HEALTH  !" if HealthPanel.trouble(_player) else "HEALTH"
	_tabs[1].modulate = Color(1.0, 0.6, 0.5) if HealthPanel.trouble(_player) else Color.WHITE


## Everything gets smaller together when the window has no room for it.
func _fit() -> void:
	var center := $Root/Center as Control
	var needs := ($Root/Center/Row as Control).get_combined_minimum_size() + Vector2.ONE * MARGIN * 2.0
	center.pivot_offset = center.size * 0.5
	center.scale = Vector2.ONE * minf(1.0, minf(root_control.size.x / needs.x, root_control.size.y / needs.y))


func _process(_delta: float) -> void:
	if is_open() and container == null:
		_name_tabs()


func _fill(grid: GridContainer, inv: Inventory, from: int, to: int) -> void:
	grid.columns = COLUMNS
	if grid == container_grid:
		grid.columns = 6 if to - from > 6 else 3
	for old in grid.get_children():
		grid.remove_child(old)
		old.queue_free()
	for i in range(from, to):
		var is_key := inv == _player.inventory and i < inv.hotbar_size
		var slot := ItemSlot.new().setup(inv, i, SLOT, StringName("hotbar_%d" % (i + 1)) if is_key else &"")
		slot.pressed.connect(_on_slot_pressed)
		slot.hovered.connect(_on_slot_hovered)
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


func _on_slot_hovered(slot: ItemSlot, on: bool) -> void:
	if on:
		_under_mouse = slot
	elif _under_mouse == slot:
		_under_mouse = null
	_show_details()


func _select(slot: ItemSlot) -> void:
	if is_instance_valid(_selected):
		_selected.highlighted = false
	_selected = slot
	if slot:
		slot.highlighted = true
	_show_details()


func _show_details() -> void:
	# What the mouse is over tells about itself; the buttons are for what was clicked.
	var shown := _under_mouse if is_instance_valid(_under_mouse) and _under_mouse.stack() else _selected
	var s := shown.stack() if is_instance_valid(shown) else null
	var mine := s != null and shown.inventory == _player.inventory
	use_button.disabled = not mine or not s.item.is_usable()
	use_button.text = "Use"
	if s and s.item.is_weapon():
		use_button.text = "Equip"
	elif s and s.item.is_structure():
		use_button.text = "Build"
	drop_button.disabled = not mine
	_drop_one.disabled = not mine or s.count < 2
	if s == null:
		item_name.text = "Nothing selected"
		item_text.text = "Hold the mouse over something, or click it."
		return
	item_name.text = s.item.display_name + (" x%d" % s.count if s.count > 1 else "")
	var effect := s.item.effect_text()
	item_text.text = "%s\n%.1f kg%s" % [s.item.description, s.weight(), "  ·  " + effect if effect else ""]
