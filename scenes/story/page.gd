## A sheet of paper lying in the world. Reading it opens it and puts it in the journal.
class_name Page
extends Node3D

signal read

var data: NoteData

static var _materials := {}


static func place(parent: Node, p_data: NoteData, at: Transform3D) -> Page:
	var p := Page.new()
	p.name = "Page_" + p_data.id
	p.data = p_data
	p.transform = at
	parent.add_child(p)
	return p


func _ready() -> void:
	add_to_group("page")
	_make_sheets()
	var it := Interactable.create(Vector3(0.5, 0.45, 0.5), Vector3.UP * 0.12, "Read: " + data.title)
	it.interacted.connect(func(_p: Player) -> void: read.emit())
	add_child(it)


func _make_sheets() -> void:
	var sheets := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.21, 0.008, 0.29)
	box.material = _look(data.paper)
	sheets.mesh = box
	sheets.rotation.y = hash(data.id) % 100 * 0.008 - 0.4
	sheets.position.y = 0.012
	sheets.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheets.visibility_range_end = 40.0
	add_child(sheets)


## Paper with lines of writing; a touch of its own light so that it is found in the dark.
static func _look(paper: Color) -> StandardMaterial3D:
	if _materials.has(paper):
		return _materials[paper]
	var img := Image.create(48, 64, false, Image.FORMAT_RGB8)
	img.fill(paper)
	for row in range(8, 58, 5):
		var end := 42 - (row * 7) % 15
		for x in range(6, end):
			if (x * 5 + row * 3) % 11 != 0:
				img.set_pixel(x, row, paper * 0.35)
				img.set_pixel(x, row + 1, paper * 0.6)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_scale = Vector3(3, 2, 1)                 # a box shows a sixth of the picture on each side
	m.uv1_offset = Vector3(0, 0, 0)
	m.roughness = 0.95
	m.emission_enabled = true
	m.emission = paper * 0.16
	_materials[paper] = m
	return m
