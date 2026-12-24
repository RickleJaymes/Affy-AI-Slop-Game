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
	if data.tape:
		_make_recorder()
	else:
		_make_sheets()
	var it := Interactable.create(Vector3(0.5, 0.45, 0.5), Vector3.UP * 0.12, "%s: %s" % [verb(), data.title])
	it.interacted.connect(func(_p: Player) -> void: read.emit())
	add_child(it)


func verb() -> String:
	return "Play" if data.tape else "Read"


## A pocket recorder with one of June's tapes in it, and a small red light so that it is found.
func _make_recorder() -> void:
	var k := MeshKit.new()
	k.block(Vector3(0.17, 0.045, 0.26), MeshKit.place(Vector3(0, 0.024, 0)), Color(0.075, 0.075, 0.085), 0.3, 0.45, 0.008)
	k.block(Vector3(0.12, 0.006, 0.09), MeshKit.place(Vector3(0, 0.047, 0.03)), Color(0.72, 0.68, 0.58), 0.0, 0.6, 0.002)
	k.block(Vector3(0.1, 0.004, 0.022), MeshKit.place(Vector3(0, 0.051, 0.05)), Color(0.55, 0.1, 0.08), 0.0, 0.6, 0.001)
	for i in 5:
		k.block(Vector3(0.022, 0.014, 0.024), MeshKit.place(Vector3(-0.056 + i * 0.028, 0.05, 0.112)), Color(0.4, 0.05, 0.04) if i == 4 else Color(0.45, 0.45, 0.45), 0.4, 0.4, 0.002)
	for i in 5:
		k.block(Vector3(0.12, 0.004, 0.006), MeshKit.place(Vector3(0, 0.048, -0.05 - i * 0.013)), Color(0.02, 0.02, 0.02), 0.0, 0.8, 0.001)
	k.instance(self, Vector3.ZERO, 40.0).rotation.y = hash(data.id) % 100 * 0.008 - 0.4
	var lamp := MeshInstance3D.new()
	var dot := SphereMesh.new()
	dot.radius = 0.009
	dot.height = 0.018
	dot.radial_segments = 8
	dot.rings = 4
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.9, 0.08, 0.04)
	dot.material = glow
	lamp.mesh = dot
	lamp.position = Vector3(0.03, 0.055, -0.03)
	lamp.visibility_range_end = 30.0
	add_child(lamp)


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
