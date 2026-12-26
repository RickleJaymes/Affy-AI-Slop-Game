## Crafting menu next to the backpack: kinds on top, a picture for every recipe, below it what the
## chosen one costs and how many to make, and the work in hand. The pictures scroll, everything else
## always stays on the screen. Over the details the mouse wheel changes the amount.
class_name CraftingPanel
extends PanelContainer

const WIDTH := 612.0
const COLUMNS := 7
const GRID_HEIGHT := 3.5 * (RecipeTile.SIDE + 6.0)     ## half a row more than fits, so one sees that it goes on
const WIDE_COLUMNS := 3           ## guns made from parts: side on, with their names
const TABS := {"All": [], "Build": [ItemData.Category.STRUCTURE], "Ammo": [ItemData.Category.AMMO], "Weapons": [ItemData.Category.WEAPON], "Medical": [ItemData.Category.MEDICAL], "Legends": []}

var chosen: RecipeData
var amount := 1
var craft_button: Button
var track_button: Button
var tiles: Array[RecipeTile] = []
var _grid: GridContainer
var _shelf: ScrollContainer

var _player: Player
var _tabs: Array[Button] = []
var _detail: Control
var _amount_label: Label
var _queue: CraftQueue


func setup(player: Player) -> void:
	_player = player
	_build()
	_queue.setup(player.crafter)
	player.inventory.changed.connect(refresh)
	_show_kind("All")


## Brings every number up to date.
func refresh() -> void:
	if not is_visible_in_tree() or _player == null:
		return
	for tile in tiles:
		tile.can_make = tile.recipe.times(_player.inventory) if _player.crafter.can_make_here(tile.recipe) else 0
		tile.known = tile.recipe.is_known()
	_update()


func choose(recipe: RecipeData) -> void:
	if recipe != chosen:
		chosen = recipe
		amount = 1
	for tile in tiles:
		tile.selected = tile.recipe == chosen
	_update()


func change_amount(step: int) -> void:
	amount += step
	_update()


## Starts making `count` of the chosen thing.
func craft(count := amount) -> void:
	if _player.crafter.enqueue(chosen, count) > 0:
		amount = 1
	_update()


func _process(_delta: float) -> void:
	if _player and is_visible_in_tree() and not _player.crafter.queue.is_empty():
		_update()      # what is on the list already isn't free for more


func _update() -> void:
	if chosen == null:
		return
	var most := _player.crafter.affordable(chosen)
	amount = clampi(amount, 1, maxi(most, 1))
	_amount_label.text = str(amount)
	track_button.set_pressed_no_signal(_player.crafter.goal == chosen)
	track_button.text = "TRACKED" if track_button.button_pressed else "TRACK"
	var here := _player.crafter.can_make_here(chosen)
	craft_button.disabled = most == 0 or not here or not chosen.is_known()
	craft_button.text = "CRAFT" if amount == 1 else "CRAFT %d" % amount
	if most == 0:
		craft_button.text = "NOT ENOUGH" if _player.crafter.queue.is_empty() or not chosen.can_craft(_player.inventory) else "ALL PLANNED"
	if not chosen.is_known():
		craft_button.text = "NOT LEARNED YET"
	elif not here:
		craft_button.text = "NEEDS " + RecipeData.STATIONS[chosen.station]
	_detail.queue_redraw()


func _show_kind(kind: String) -> void:
	for tab in _tabs:
		tab.button_pressed = tab.text == kind.to_upper()
	var first: RecipeTile = null
	_grid.columns = WIDE_COLUMNS if kind == "Legends" else COLUMNS
	for tile in tiles:
		tile.named = kind == "Legends"
		tile.visible = (is_legend(tile.recipe) == (kind == "Legends") or (kind == "Weapons" and tile.recipe.result.legendary)) and (TABS[kind].is_empty() or TABS[kind].has(tile.recipe.result.category))
		if tile.visible and first == null:
			first = tile
	_shelf.scroll_vertical = 0
	if chosen == null or not _tile(chosen).visible:
		choose(first.recipe)


## Legendary guns, and taking others apart for what they need, have a page to themselves. The guns are among the weapons, too.
static func is_legend(recipe: RecipeData) -> bool:
	return recipe.result.legendary or recipe.result.icon == ItemData.Icon.PARTS


func _tile(recipe: RecipeData) -> RecipeTile:
	return tiles[tiles.find_custom(func(t: RecipeTile) -> bool: return t.recipe == recipe)]


# ---------------------------------------------------------------- building it

func _build() -> void:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = WIDTH
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"Title"
	title.text = "CRAFTING"
	box.add_child(title)

	var tab_row := _row(box, 5)
	for kind: String in TABS:
		var tab := _button(tab_row, kind.to_upper(), _show_kind.bind(kind), 15)
		tab.toggle_mode = true
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		_tabs.append(tab)

	var grid := GridContainer.new()
	_grid = grid
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	_shelf = ScrollContainer.new()
	_shelf.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_shelf.custom_minimum_size.y = GRID_HEIGHT
	_shelf.add_child(grid)
	box.add_child(_shelf)
	for recipe in Items.recipes:
		var tile := RecipeTile.new(recipe)
		tile.picked.connect(choose.bind(recipe))
		tile.quick.connect(func() -> void: craft(1))
		grid.add_child(tile)
		tiles.append(tile)

	_detail = Control.new()
	_detail.custom_minimum_size = Vector2(WIDTH, 172)
	_detail.draw.connect(_draw_detail)
	_detail.gui_input.connect(_on_wheel)
	box.add_child(_detail)

	var row := _row(box, 6)
	_button(row, "-", func() -> void: change_amount(-1), 22).custom_minimum_size.x = 46
	_amount_label = Label.new()
	_amount_label.custom_minimum_size.x = 46
	_amount_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_amount_label.add_theme_font_override("font", HudDraw.HEAD)
	_amount_label.add_theme_font_size_override("font_size", 26)
	row.add_child(_amount_label)
	_button(row, "+", func() -> void: change_amount(1), 22).custom_minimum_size.x = 46
	_button(row, "MAX", func() -> void: change_amount(Crafter.MAX_QUEUE), 16).custom_minimum_size.x = 66
	track_button = _button(row, "TRACK", func() -> void:
		_player.crafter.track(chosen)
		_update(), 16)
	track_button.toggle_mode = true
	track_button.custom_minimum_size.x = 84
	track_button.tooltip_text = "Shows on the screen what you still need for it"
	craft_button = _button(row, "CRAFT", func() -> void: craft(), 22)
	craft_button.size_flags_horizontal = SIZE_EXPAND_FILL
	craft_button.custom_minimum_size.y = 50
	craft_button.add_theme_stylebox_override("normal", get_theme_stylebox("pressed", "Button"))

	_queue = CraftQueue.new()
	box.add_child(_queue)


func _row(parent: Control, gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	return row


func _button(parent: Control, text: String, action: Callable, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _on_wheel(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			change_amount(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			change_amount(-1)


# ---------------------------------------------------------------- what it is and what it takes

func _draw_detail() -> void:
	if chosen == null:
		return
	var item := chosen.result
	var wide := _detail.size.x          # the tabs may make the panel wider than WIDTH
	HudDraw.plate(_detail, Rect2(Vector2.ZERO, _detail.size), Color(HudDraw.PLATE, 0.5), 10)
	if not chosen.is_known():
		HudDraw.text(_detail, Vector2(18, 40), "YOU DON'T KNOW HOW YET", 24, HudDraw.MUTED)
		HudDraw.paragraph(_detail, Vector2(18, 54), "Somebody ahead of you wrote it down. Follow the road, and read what is left for you.", wide - 36, 16, HudDraw.MUTED)
		return
	ItemIcon.paint(_detail, item, Rect2(12, 10, 92, 92))
	var x := 118.0
	var title := item.display_name.to_upper() + (" x%d" % (chosen.amount * amount) if chosen.amount * amount > 1 else "")
	HudDraw.text(_detail, Vector2(x, 32), title, 24, HudDraw.GOLD if item.legendary else HudDraw.BONE)
	HudDraw.text(_detail, Vector2(wide - 14, 31), ("%s   ·   " % RecipeData.STATIONS[chosen.station].capitalize() if chosen.station else "") + "%s s" % String.num(_player.crafter.time_for(chosen) * amount, 1), 17,
			HudDraw.GREEN if _player.crafter.can_make_here(chosen) else HudDraw.AMBER, 1)
	HudDraw.paragraph(_detail, Vector2(x, 40), item.description, wide - x - 14, 14, HudDraw.MUTED)
	HudDraw.text(_detail, Vector2(x, 100), _facts(item), 16, HudDraw.AMBER)
	var w := (wide - 24.0 - 8.0 * (maxi(chosen.ingredients.size(), 2) - 1)) / maxi(chosen.ingredients.size(), 2)
	var i := 0
	for id: StringName in chosen.ingredients:
		_draw_cost(Rect2(12 + i * (w + 8), 116, w, 46), Items.get_item(id), chosen.ingredients[id] * amount)
		i += 1


func _draw_cost(r: Rect2, item: ItemData, need: int) -> void:
	var have := _player.inventory.count(item.id)
	var tone := HudDraw.GREEN if have >= need else HudDraw.RED.lightened(0.15)
	HudDraw.plate(_detail, r, Color(tone, 0.1), 7)
	ItemIcon.paint(_detail, item, Rect2(r.position + Vector2(5, 4), Vector2(38, 38)))
	var end := r.position + Vector2(r.size.x - 10, 30)
	end.x -= HudDraw.text(_detail, end, " / %d" % need, 16, HudDraw.MUTED, 1)
	end.x -= HudDraw.text(_detail, end, str(have), 21, tone, 1) + 6.0
	var room := end.x - r.position.x - 52.0
	var size_ := 16
	while size_ > 10 and HudDraw.HEAD.get_string_size(item.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x > room:
		size_ -= 1
	HudDraw.text(_detail, r.position + Vector2(52, 29), item.display_name, size_, HudDraw.BONE)


func _facts(item: ItemData) -> String:
	var facts: Array[String] = ["You have %d" % _player.inventory.count(item.id)]
	if item.is_structure():
		facts.append("%d strength" % item.structure.max_health)
	elif item.is_weapon():
		facts.append("%d damage" % item.weapon.damage)
	elif item.effect_text() != "":
		facts.append(item.effect_text())
	return "   ·   ".join(facts)
