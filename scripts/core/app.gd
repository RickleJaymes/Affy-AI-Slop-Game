## Application-level helpers.
class_name App


## Clean shutdown: silence audio, give the audio thread a moment to release playbacks, then quit.
static func quit(tree: SceneTree, exit_code := 0) -> void:
	AudioManager.stop_all()
	await tree.create_timer(0.15, true, false, true).timeout
	tree.quit(exit_code)
