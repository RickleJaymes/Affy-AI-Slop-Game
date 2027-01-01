## Something one can use: a prompt, and what is asked of the host when it's done.
class_name Thing
extends Node3D

var prompt := ""
var sub := ""                   ## a second, smaller line: what it does, or how it stands
var tint := Color.TRANSPARENT   ## the colour of the thing itself, when that is its name
var hold := 0.0                 ## seconds the key is held
var what := ""                  ## World.ask(what, args)
var args: Array = []
var reach := 2.3
var enabled := true
var walk_over := false          ## taken without a key
var mark := 0.0                 ## height of the little dot that says one can use this


static func make(into: Node, at: Vector3, p_prompt: String, p_what: String, p_args: Array, p_hold := 0.0, p_reach := 2.3) -> Thing:
	var t := Thing.new()
	t.position = at
	t.prompt = p_prompt
	t.what = p_what
	t.args = p_args
	t.hold = p_hold
	t.reach = p_reach
	into.add_child(t)
	t.add_to_group("things")
	return t


func model(mesh: Mesh, at := Transform3D.IDENTITY) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.transform = at
	add_child(m)
	return m
