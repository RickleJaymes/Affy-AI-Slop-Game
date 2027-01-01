## How everything on the screen looks: colours, type, panels, buttons, faces.
class_name Ui

const INK := Color(0.075, 0.07, 0.085)
const PAPER := Color(0.93, 0.87, 0.74)
const BONE := Color(0.95, 0.93, 0.88)
const DIM := Color(0.68, 0.66, 0.62)
const AMBER := Color(1.0, 0.72, 0.28)
const RED := Color(0.92, 0.24, 0.17)
const GREEN := Color(0.55, 0.8, 0.36)

## For those who can't tell red from green: [bad, good, careful]
const PALETTES := [[Color(0.92, 0.24, 0.17), Color(0.55, 0.8, 0.36), Color(1.0, 0.72, 0.28)], [Color(0.95, 0.45, 0.05), Color(0.3, 0.65, 0.98), Color(0.98, 0.88, 0.35)], [Color(0.98, 0.3, 0.5), Color(0.2, 0.8, 0.85), Color(0.95, 0.9, 0.85)]]

static var _fonts := {}
static var _faces := {}


static func bad() -> Color:
	return PALETTES[int(Settings.get_value("colors"))][0]


static func good() -> Color:
	return PALETTES[int(Settings.get_value("colors"))][1]


static func careful() -> Color:
	return PALETTES[int(Settings.get_value("colors"))][2]


## A size of letters, as large as the player wants them.
static func pt(size: float) -> int:
	return roundi(size * float(Settings.get_value("text_size")))


## "text", "bold", "title" (narrow and heavy), "hand" (leaning)
static func font(kind: String) -> Font:
	if not _fonts.has(kind):
		var f := FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		match kind:
			"bold":
				f.variation_embolden = 0.75
			"title":
				f.variation_embolden = 1.25
				f.variation_transform = Transform2D(Vector2(0.8, 0), Vector2(0, 1.08), Vector2.ZERO)
				f.spacing_glyph = 1
			"hand":
				f.variation_transform = Transform2D(Vector2(0.94, 0.0), Vector2(0.18, 1.0), Vector2.ZERO)
				f.variation_embolden = 0.25
		_fonts[kind] = f
	return _fonts[kind]


static func label(text: String, size := 20, color := BONE, kind := "text") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func shadow(l: Label, much := 0.75) -> Label:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, much))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 4)
	return l


static func box(color: Color, pad := 16, edge := Color.TRANSPARENT, side := -1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(4)
	s.corner_detail = 2
	s.set_content_margin_all(pad)
	if edge.a > 0.0:
		s.border_color = edge
		if side < 0:
			s.set_border_width_all(2)
		else:
			s.set_border_width(side, 5)
	return s


static func panel(color := Color(INK, 0.92), pad := 20, edge := Color.TRANSPARENT, side := -1) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color, pad, edge, side))
	return p


static func button(text: String, act: Callable, size := 24) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", font("bold"))
	b.add_theme_font_size_override("font_size", size)
	for s: Array in [["normal", Color(INK, 0.0), Color.TRANSPARENT], ["hover", Color(AMBER, 0.16), AMBER], ["focus", Color(AMBER, 0.12), AMBER], ["pressed", Color(AMBER, 0.32), AMBER], ["disabled", Color(INK, 0.0), Color.TRANSPARENT]]:
		var st := box(s[1], 9, s[2], SIDE_LEFT)
		st.content_margin_left = 18
		st.content_margin_right = 18
		b.add_theme_stylebox_override(s[0], st)
	b.add_theme_color_override("font_color", BONE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.45))
	b.pressed.connect(func() -> void:
		Sound.ui("item_pickup", -14.0, 0.8)
		act.call())
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			b.grab_focus())
	return b


static func field(hint: String, most: int, width := 420) -> LineEdit:
	var f := LineEdit.new()
	f.placeholder_text = hint
	f.max_length = most
	f.custom_minimum_size.x = width
	f.add_theme_font_size_override("font_size", 24)
	f.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0.45), 11, Color(BONE, 0.25)))
	f.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0.0), 11, AMBER))
	return f


static func gap(high: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, high)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func rows(space := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", space)
	return v


static func cols(space := 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", space)
	return h


static func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


static func color_of(who: String) -> Color:
	if Data.CAST.has(StringName(who)):
		return Data.CAST[StringName(who)].color
	return {"gob": Color(0.95, 0.72, 0.25), "doc": Color(0.45, 0.85, 0.75), "old_man": Color(0.9, 0.84, 0.7), "dukes": Color(0.5, 0.88, 0.95), "scrappy": Color(0.95, 0.93, 0.85), "blank": Color(0.75, 0.72, 0.8)}.get(who, BONE)


static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


## A picture of somebody's head, taken once. Until it's there the texture is empty.
static func face(into: Node, who: String) -> Texture2D:
	if _faces.has(who):
		return _faces[who]
	if DisplayServer.get_name() == "headless" or who in ["blank", "scrappy"]:
		var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
		_faces[who] = ImageTexture.create_from_image(img)
		return _faces[who]
	var v := SubViewport.new()
	v.size = Vector2i(224, 224)
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	into.get_tree().root.add_child.call_deferred(v)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0, 0, 0, 0)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.6, 0.66, 0.8)
	e.environment.ambient_light_energy = 0.75
	e.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	v.add_child(e)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.6, 3.14 - 0.75, 0)
	sun.light_color = Color(1.0, 0.88, 0.7)
	sun.light_energy = 1.5
	v.add_child(sun)
	var b := Body.new()
	b.setup(People.dead(&"dukes", 0) if who == "dukes" else People.survivor(StringName(who)), who == "dukes")
	v.add_child(b)
	var cam := Camera3D.new()
	cam.fov = 24.0
	v.add_child(cam)
	cam.look_at_from_position(Vector3(-0.42, 1.72, -1.45), Vector3(0, 1.62, 0))
	b.animate.call_deferred(0.016)
	_faces[who] = v.get_texture()
	return _faces[who]
