## Turns a running game into plain data and back. Every system describes itself with
## save_state() / load_state(); this decides which ones there are and in which order they wake up.
class_name RunState


static func can_capture(game: Game) -> bool:
	return game.clock != null and GameState.running and game.player.role.data != null and not game.player.health.is_dead()


static func capture(game: Game) -> Dictionary:
	var tree := game.get_tree()
	return {
		"stats": GameState.save_state(),
		"clock": game.clock.save_state(),
		"waves": game.spawner.save_state(),
		"player": game.player.save_state(),
		"jobs": game.jobs.save_state(),
		"story": game.story.save_state(),
		"exit_open": game.extraction != null and game.extraction.state != Extraction.State.CLOSED,
		"structures": tree.get_nodes_in_group("structure").map(func(s: Structure) -> Dictionary: return s.save_state()),
		"containers": tree.get_nodes_in_group("loot_container").filter(func(c: LootContainer) -> bool:
			return c.searched).map(func(c: LootContainer) -> Dictionary: return c.save_state(game.world)),
		"loot": (game.get_node("Loot") as LootDirector).save_state(),
	}


## Called by the Game scene while it gets ready, before the horde and the loot are set up.
static func apply(game: Game, state: Dictionary) -> void:
	var tree := game.get_tree()
	GameState.load_state(state.stats)
	game.clock.load_state(state.clock)
	game.spawner.load_state(state.waves)
	game.player.load_state(state.player)
	game.jobs.load_state(state.jobs)
	game.story.load_state(state.get("story", {}))
	if state.exit_open and game.extraction:
		game.extraction.open.call_deferred()
	var root := tree.get_first_node_in_group("structure_root")
	for s: Dictionary in state.structures:
		if Items.has(s.id):
			Structure.spawn(root, Items.get_item(s.id).structure, s.at).load_state(s, game.player.role)
	var by_place := {}
	for c: LootContainer in tree.get_nodes_in_group("loot_container"):
		by_place[c.place()] = c
	for c: Dictionary in state.containers:
		var box: LootContainer = by_place.get(c.place)
		if box == null and c.has("dropped"):      # a supply crate
			box = LootContainer.new()
			box.data = load(c.dropped)
			box.transform = c.at
			game.add_child(box)
		if box:
			box.load_state(c)
	(game.get_node("Loot") as LootDirector).load_state(state.loot)


## One line for the menu.
static func describe(state: Dictionary) -> String:
	var id: StringName = state.player.role.id
	for data in ClassData.all():
		if data.id == id:
			return "Day %d   ·   %s, level %d   ·   %d kills" % [state.clock.day, data.display_name, state.player.role.level, state.stats.kills]
	return "Day %d" % state.clock.day
