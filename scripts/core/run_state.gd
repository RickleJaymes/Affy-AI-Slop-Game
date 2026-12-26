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
	return {
		"stats": {"kills": 0, "headshots": 0, "time": GameState.time_survived},
		"clock": game.clock.save_state(),
		"waves": game.spawner.save_state(),
		"story": game.story.save_state(),
		"structures": [],
		"broken": _broken(game),
		"containers": _containers(game).filter(func(c: Dictionary) -> bool: return c.has("dropped")),
		"gas": _gas(game),
	}


## A guest's own things, kept by the host for the next time they play.
static func capture_guest(game: Game) -> Dictionary:
	return {"player": game.player.save_state()}


static func _broken(game: Game) -> PackedInt32Array:
	var things := Breakables.of(game.get_tree())
	return things.save_state() if things else PackedInt32Array()


static func _gas(game: Game) -> float:
	var pumps := GasPumps.of(game.get_tree())
	return pumps.left if pumps else GasPumps.TANK


static func _containers(game: Game) -> Array:
	return game.get_tree().get_nodes_in_group("loot_container").filter(func(c: LootContainer) -> bool:
		return c.searched).map(func(c: LootContainer) -> Dictionary: return c.save_state(game.world))


static func capture(game: Game) -> Dictionary:
	var tree := game.get_tree()
	return {
		"stats": GameState.save_state(),
		"clock": game.clock.save_state(),
		"waves": game.spawner.save_state(),
		"player": game.player.save_state(),
		"story": game.story.save_state(),
		"structures": tree.get_nodes_in_group("structure").map(func(s: Structure) -> Dictionary: return s.save_state()),
		"broken": _broken(game),
		"containers": _containers(game),
		"gas": _gas(game),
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
	if GasPumps.of(tree):                         # saves from before 4.2 have it in "cars", with cars that are wrecks now
		GasPumps.of(tree).set_left(state.get("gas", state.get("cars", {}).get("left", GasPumps.TANK)))
	game.story.load_state(state.get("story", {}))
	if Breakables.of(tree):
		Breakables.of(tree).load_state(state.get("broken", PackedInt32Array()))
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
