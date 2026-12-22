## Registry of every ItemData in resources/items/, by id.
extends Node

const DIR := "res://resources/items/"

var _by_id := {}


func _init() -> void:
	# list_directory also works in exported builds, where .tres files are converted.
	for file in ResourceLoader.list_directory(DIR):
		var item := load(DIR + file) as ItemData
		if item:
			_by_id[item.id] = item


func get_item(id: StringName) -> ItemData:
	if not _by_id.has(id):
		push_error("Unknown item id: %s" % id)
	return _by_id.get(id)


func all() -> Array:
	return _by_id.values()


func stack(id: StringName, count := 1) -> ItemStack:
	return ItemStack.create(get_item(id), count)
