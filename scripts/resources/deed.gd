## Things done in the story and for the people in town that a legend is waiting for:
## "chapter:<id>", "favour:<who>" or "jobs:<how many>". Read from what the story already knows, so
## it is the same for everybody in the game, for newcomers and after loading.
class_name Deed


static func done(deed: StringName, tree: SceneTree) -> bool:
	var kind := deed.get_slice(":", 0)
	var what := deed.get_slice(":", 1)
	if kind == "jobs":
		var board := tree.get_first_node_in_group("job_board") as JobBoard
		return board != null and board.finished >= int(what)
	var story := tree.get_first_node_in_group("story") as StoryLine
	if story == null:
		return false
	if kind == "favour":
		return story.favours.steps.get(StringName(what), Favours.Step.UNASKED) == Favours.Step.DONE
	return _chapter(what) < story.step


## What has to be done, for the skill screen.
static func text(deed: StringName) -> String:
	var what := deed.get_slice(":", 1)
	match deed.get_slice(":", 0):
		"jobs":
			return "Finish %s side jobs" % what
		"favour":
			return "Do %s a favour" % CharacterData.find(StringName(what)).display_name
	return "Story, chapter %d: \"%s\"" % [_chapter(what) + 1, ChapterData.all()[_chapter(what)].title]


static func _chapter(id: String) -> int:
	return ChapterData.ORDER.find(id)
