## Crafting list shown next to the backpack. One row per RecipeData, built automatically.
class_name CraftingPanel
extends PanelContainer

const HAVE := Color(0.7, 0.85, 0.6)
const MISSING := Color(0.95, 0.45, 0.38)

@onready var list: VBoxContainer = %RecipeList

var _player: Player
var _rows: Array[Dictionary] = []


func setup(player: Player) -> void:
	_player = player
	for recipe in Items.recipes:
		_rows.append(_make_row(recipe))
	_player.inventory.changed.connect(refresh)


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or _player == null:
		return
	for row in _rows:
		var recipe: RecipeData = row.recipe
		var waiting := _player.crafter.queued(recipe)
		var current: bool = waiting > 0 and _player.crafter.queue[0] == recipe
		row.bar.value = _player.crafter.progress() if current else 0.0
		row.button.text = "Craft" if waiting == 0 else "Making %d" % waiting


func refresh() -> void:
	if not is_visible_in_tree():
		return
	for row in _rows:
		var recipe: RecipeData = row.recipe
		row.button.disabled = not recipe.can_craft(_player.inventory)
		row.icon.modulate.a = 0.45 if row.button.disabled else 1.0
		for id: StringName in row.costs:
			var label: Label = row.costs[id]
			var have := _player.inventory.count(id)
			label.text = "%s %d/%d" % [Items.get_item(id).display_name, have, recipe.ingredients[id]]
			label.add_theme_color_override("font_color", HAVE if have >= recipe.ingredients[id] else MISSING)


## Shift+click makes five.
func _craft(recipe: RecipeData) -> void:
	_player.crafter.enqueue(recipe, 5 if Input.is_key_pressed(KEY_SHIFT) else 1)


func _make_row(recipe: RecipeData) -> Dictionary:
	var item := recipe.result
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.tooltip_text = item.description
	list.add_child(row)

	var icon := Control.new()
	icon.custom_minimum_size = Vector2(46, 46)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func() -> void: ItemIcon.paint(icon, item, Rect2(Vector2.ZERO, icon.size)))
	row.add_child(icon)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(_label(item.display_name + (" x%d" % recipe.amount if recipe.amount > 1 else ""), 17))
	var cost_row := HBoxContainer.new()
	cost_row.add_theme_constant_override("separation", 14)
	text.add_child(cost_row)
	var costs := {}
	for id: StringName in recipe.ingredients:
		costs[id] = _label("", 13)
		cost_row.add_child(costs[id])
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 3)
	bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.85, 0.5, 0.2)
	bar.add_theme_stylebox_override("fill", fill)
	text.add_child(bar)

	var button := Button.new()
	button.text = "Craft"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(112, 0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 15)
	button.pressed.connect(_craft.bind(recipe))
	row.add_child(button)
	return {"recipe": recipe, "button": button, "icon": icon, "costs": costs, "bar": bar}


func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	return l
