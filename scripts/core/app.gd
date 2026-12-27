## Application-level helpers: moving between the menu and the game, and shutting down.
class_name App

const GAME := "res://scenes/main/game.tscn"
const MENU := "res://scenes/main/main_menu.tscn"

static var _changing := false
## A screen covers the game: controls are off and other screens stay shut. Alone the world stands
## still as well; with friends it goes on.
static var _frozen := false


static func freeze(tree: SceneTree, on: bool) -> void:
	_frozen = on
	tree.paused = on and not Net.active


static func is_frozen(tree: SceneTree) -> bool:
	return _frozen or tree.paused


static func is_changing() -> bool:
	return _changing


## A fresh run; the choice of character comes first.
static func new_run(tree: SceneTree) -> void:
	SaveSystem.pending = {}
	await _change(tree, GAME)


static func continue_run(tree: SceneTree, state: Dictionary) -> void:
	SaveSystem.pending = state
	await _change(tree, GAME)


## Measures how fast the game runs here. The saved run stays as it is.
static func benchmark(tree: SceneTree) -> void:
	Benchmark.wanted = true
	await new_run(tree)


static func to_menu(tree: SceneTree) -> void:
	if Net.guest:                # a visited town has nobody left to run it
		tree.paused = true
	Net.leave()
	SaveSystem.pending = {}
	await _change(tree, MENU)


## Swaps the scene behind a loading screen, which also covers the first, slowest frames.
static func _change(tree: SceneTree, scene: String) -> void:
	if _changing:
		return
	_changing = true
	var cover := _make_cover()
	tree.root.add_child(cover)
	AudioManager.stop_all()
	GameState.running = false
	# The cover has to be on screen before the loading blocks everything.
	for i in 3:
		await tree.process_frame
	freeze(tree, false)
	tree.change_scene_to_file(scene)
	await tree.scene_changed
	for i in 6:
		await tree.process_frame
	_changing = false
	Graphics.settle()
	var tw := cover.create_tween()
	tw.tween_property(cover.get_child(0), "modulate:a", 0.0, 0.45)
	tw.tween_callback(cover.queue_free)


static func _make_cover() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var black := ColorRect.new()
	black.color = Color(0.012, 0.014, 0.017)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(black)
	var label := Label.new()
	label.text = "LOADING"
	label.theme_type_variation = &"Title"
	label.set_anchors_preset(Control.PRESET_CENTER)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	black.add_child(label)
	return layer


## Clean shutdown: save, freeze the game, silence audio, give the audio thread a moment of real
## time to release its playbacks, then quit.
static func quit(tree: SceneTree, exit_code := 0) -> void:
	SaveSystem.save_run()
	Records.flush()
	Net.leave()
	tree.paused = true
	AudioManager.stop_all()
	var until := Time.get_ticks_msec() + 150
	while Time.get_ticks_msec() < until:
		await tree.process_frame
	tree.quit(exit_code)
