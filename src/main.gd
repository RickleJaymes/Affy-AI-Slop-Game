## Shows the title or a level, and minds the mouse and the pause.
extends Node

var menu := Menu.new()
var _back: World
var _cover: ColorRect
var _busy := 0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if not Game.testing:
		for a in OS.get_cmdline_user_args():             # -- --test=coop|feature_test|campaign, also in an exported game
			if a.begins_with("--test="):
				add_child((load("res://tools/%s.tscn" % a.trim_prefix("--test=")) as PackedScene).instantiate())
				return
	Game.main = self
	menu.main = self
	add_child(menu)
	menu.shut()
	var c := CanvasLayer.new()
	c.layer = 30
	_cover = ColorRect.new()
	_cover.color = Color(0.03, 0.025, 0.035)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_cover)
	Ui.full(_cover)
	var l := Ui.label("NO PULSE", 60, Ui.BONE, "title")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cover.add_child(l)
	Ui.full(l)
	add_child(c)
	if not Game.testing:
		show_menu()


func _clear() -> void:
	if _back:
		_back.queue_free()
		remove_child(_back)
		_back = null
	if Game.world:
		remove_child(Game.world)
		Game.world.queue_free()
		Game.world = null


func show_menu() -> void:
	_busy += 1
	var mine := _busy
	_cover.visible = true
	get_tree().paused = false
	for c in get_children():
		if c is World:
			remove_child(c)
			c.queue_free()
	_back = null
	Game.world = null
	Game.run = {}
	await get_tree().process_frame
	await get_tree().process_frame
	if mine != _busy:
		return
	Game.run = Game.fresh()
	_back = Menu.Backdrop.new()
	_back.process_mode = PROCESS_MODE_PAUSABLE
	add_child(_back)
	_back.build({})
	menu.open(false)
	_cover.visible = false
	mind_mouse()


## Builds the level everybody goes to. Whoever is quicker waits for nobody; the story does.
func show_level(level: Dictionary) -> void:
	if level.is_empty():
		return
	_busy += 1
	var mine := _busy
	_cover.visible = true
	menu.shut()
	_clear()
	await get_tree().process_frame
	await get_tree().process_frame
	if mine != _busy:
		return
	var w := World.new()
	w.process_mode = PROCESS_MODE_PAUSABLE
	add_child(w)
	Game.world = w
	w.build(level)
	_cover.visible = false
	mind_mouse()
	Net.arrive(w.serial)
	Game.level_changed.emit()
	var left := 8.0
	while left > 0.0 and Net.active and not Net.guest and Net.roster.values().any(func(r: Dictionary) -> bool: return not r.in_game):
		await get_tree().create_timer(0.2).timeout
		left -= 0.2
	if mine == _busy and Game.world == w:
		await get_tree().create_timer(1.2).timeout
		if mine == _busy and Game.world == w:
			w.start_story()


func resume() -> void:
	menu.shut()
	get_tree().paused = false
	mind_mouse()


func mind_mouse() -> void:
	var w := Game.world
	var open := w == null or menu.is_open() or w.hud.panel_kind != ""
	if w and w.player:
		w.player.busy = open
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	get_viewport().set_input_as_handled()
	if menu.is_open():
		if not menu.back() and menu.in_game:
			resume()
	elif Game.world:
		if Game.world.hud.panel_kind != "":
			Game.world.hud.close()
		else:
			menu.open(true)
			get_tree().paused = not Net.active
			mind_mouse()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and Game.world and not menu.is_open() and not Net.active and not Game.testing and Game.world.hud.panel_kind == "":
		menu.open(true)
		get_tree().paused = true
		mind_mouse()
