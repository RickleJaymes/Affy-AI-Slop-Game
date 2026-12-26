## Things done in the campaign that a legend is waiting for: "chapter:<id>". Read from what the story
## already knows, so it is the same for everybody in the game, for newcomers and after loading.
class_name Deed


static func done(deed: StringName, tree: SceneTree) -> bool:
	var story := tree.get_first_node_in_group("story") as StoryLine
	return story != null and _chapter(deed) < story.step


## What has to be done, for the skill screen.
static func text(deed: StringName) -> String:
	return "Campaign, step %d: \"%s\"" % [_chapter(deed) + 1, ChapterData.all()[_chapter(deed)].title]


static func _chapter(deed: StringName) -> int:
	return ChapterData.ORDER.find(deed.get_slice(":", 1))
