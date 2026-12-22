## Registry of every ItemData (resources/items/, by id) and every crafting RecipeData.
extends Node

const DIR := "res://resources/items/"
const RECIPE_DIR := "res://resources/recipes/"

var recipes: Array[RecipeData] = []      ## in menu order
var _by_id := {}


func _init() -> void:
	# list_directory also works in exported builds, where .tres files are converted.
	for file in ResourceLoader.list_directory(DIR):
		var item := load(DIR + file) as ItemData
		if item:
			_by_id[item.id] = item
	for file in ResourceLoader.list_directory(RECIPE_DIR):
		var recipe := load(RECIPE_DIR + file) as RecipeData
		if recipe:
			recipes.append(recipe)
	recipes.sort_custom(func(a: RecipeData, b: RecipeData) -> bool: return a.order < b.order)


func has(id: StringName) -> bool:
	return _by_id.has(id)


func get_item(id: StringName) -> ItemData:
	if not _by_id.has(id):
		push_error("Unknown item id: %s" % id)
	return _by_id.get(id)


func all() -> Array:
	return _by_id.values()


func stack(id: StringName, count := 1) -> ItemStack:
	return ItemStack.create(get_item(id), count)
