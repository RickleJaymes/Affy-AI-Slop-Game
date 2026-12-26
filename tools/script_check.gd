## Loads every .gd in the project (with autoloads available) and every resource, so parse/compile errors surface.
## Run: godot --headless --path . res://tools/script_check.tscn
extends Node


func _ready() -> void:
	var files: Array[String] = []
	_collect("res://", files)
	var bad := 0
	for f in files:
		if f.ends_with(".tres"):
			if ResourceLoader.load(f) == null:
				print("RESOURCE FAILED: ", f)
				bad += 1
			continue
		var script := ResourceLoader.load(f, "", ResourceLoader.CACHE_MODE_IGNORE) as Script
		if script == null or not script.can_instantiate() and not script.is_abstract():
			print("SCRIPT FAILED: ", f)
			bad += 1
	print("script_check: %d files, %d failed" % [files.size(), bad])
	get_tree().quit(1 if bad else 0)


func _collect(dir: String, out: Array[String]) -> void:
	for sub in DirAccess.get_directories_at(dir):
		if not sub.begins_with(".") and sub != "build":
			_collect(dir.path_join(sub), out)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tres") or f.ends_with(".gd") and f != "script_check.gd":   # it can't reload itself while running
			out.append(dir.path_join(f))
