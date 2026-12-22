## Application-level helpers.
class_name App


## Clean shutdown: freeze the game, silence audio, give the audio thread a moment of real time
## to release its playbacks, then quit.
static func quit(tree: SceneTree, exit_code := 0) -> void:
	tree.paused = true
	AudioManager.stop_all()
	var until := Time.get_ticks_msec() + 150
	while Time.get_ticks_msec() < until:
		await tree.process_frame
	tree.quit(exit_code)
