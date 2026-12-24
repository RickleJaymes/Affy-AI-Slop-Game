## Turns a running game into plain data and back. Every system describes itself with
## save_state() / load_state(); this decides which ones there are and in which order they wake up.
class_name RunState


static func can_capture(game: Game) -> bool:
	return game.clock != null and GameState.running and game.player.role.data != null and not game.player.health.is_dead()


## The run is going, so somebody can join it. Also while the host is down.
static func is_up(game: Game) -> bool:
	return game.is_node_ready() and GameState.running and game.player.role.data != null and not App.is_changing()


static func can_capture_player(game: Game) -> bool:
	return game.is_node_ready() and GameState.running and game.player.role.data != null and not game.player.health.is_dead()


## What a friend who joins has to know. Buildings and loot come right after (see NetTown and NetLoot).
static func capture_world(game: Game) -> Dictionary:
	var state := {
		"stats": {"kills": 0, "headshots": 0, "time": GameState.time_survived},
		"clock": game.clock.save_state(),
		"waves": game.spawner.save_state(),
		"jobs": game.jobs.save_state(),
		"story": game.story.save_state(),
		"exit_open": game.extraction != null and not game.extraction.state in [Extraction.State.CLOSED, Extraction.State.GONE],
		"structures": [],
		"containers": _containers(game).filter(func(c: Dictionary) -> bool: return c.has("dropped")),
		"cars": MotorPool.of(game.get_tree()).save_state(),
	}
	for car: Dictionary in state.cars.cars:
		car.trunk = null
	return state


## A guest's own things, kept by the host for the next time they play.
static func capture_guest(game: Game) -> Dictionary:
	return {"player": game.player.save_state()}


static func _containers(game: Game) -> Array:
	return game.get_tree().get_nodes_in_group("loot_container").filter(func(c: LootContainer) -> bool:
		return c.searched and not c.has_meta(&"in_car")).map(func(c: LootContainer) -> Dictionary: return c.save_state(game.world))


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
		"containers": _containers(game),
		"cars": MotorPool.of(tree).save_state() if MotorPool.of(tree) else {},
		"loot": (game.get_node("Loot") as LootDirector).save_state(),
		"guests": Net.guests,
	}


## Called by the Game scene while it gets ready, before the horde and the loot are set up.
static func apply(game: Game, state: Dictionary) -> void:
	var tree := game.get_tree()
	GameState.load_state(state.stats)
	game.clock.load_state(state.clock)
	game.spawner.load_state(state.waves)
	if state.has("player"):
		game.player.load_state(state.player)
	if state.has("meet_at"):
		game.player.global_position = state.meet_at
		game.player.reset_physics_interpolation()
	if not Net.guest:
		Net.guests = state.get("guests", {})
	if MotorPool.of(tree) and not state.get("cars", {}).is_empty():       # before the jobs: one of them hands out a truck
		MotorPool.of(tree).load_state(state.cars)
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
		if c.has_meta(&"in_car"):
			continue
		by_place[c.place()] = c
	for c: Dictionary in state.containers:
		var box: LootContainer = by_place.get(c.place)
		if box == null and c.has("dropped"):      # a supply crate
			box = LootContainer.new()
			box.data = load(c.dropped)
			box.transform = c.at
			if c.get("crate", "") != "":
				box.set_meta(&"crate", c.crate)
			game.add_child(box)
		if box:
			box.load_state(c)
	if state.has("loot"):
		(game.get_node("Loot") as LootDirector).load_state(state.loot)


## One line for the menu.
static func describe(state: Dictionary) -> String:
	var who := CharacterData.find(state.player.role.id)
	if who:
		return "Day %d   ·   %s, level %d   ·   %d kills" % [state.clock.day, who.display_name, state.player.role.level, state.stats.kills]
	return "Day %d" % state.clock.day
