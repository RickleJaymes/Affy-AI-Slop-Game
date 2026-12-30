## Every script compiles.  godot --headless --path . res://tools/check.tscn
extends Node

func _ready() -> void:
	var bad := 0
	var n := 0
	var dirs := ["res://src", "res://tools"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			dirs.append(d.path_join(sub))
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				n += 1
				var s := load(d.path_join(f)) as GDScript
				if s == null or not s.can_instantiate():
					bad += 1
					print("BROKEN ", d.path_join(f))
	print("%d scripts, %d broken" % [n, bad])
	get_tree().quit(bad)
