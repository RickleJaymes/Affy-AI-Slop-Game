## Automated test of the playable characters: data, passives, every skill, levels, perks and the screens.
## Run: godot --headless --fixed-fps 60 --path . -- --character-test[=guns|build|sneak|extra|new|legends|lapper]   (exit code 0 = pass)
extends "res://tools/test_base.gd"

const WALKER := preload("res://resources/zombies/walker.tres")
const TANK := preload("res://resources/zombies/tank.tres")

var _manager: ZombieManager
var _role: PlayerRole
var _people: Array[CharacterData]
var _spot: Vector3            # open ground


func _run() -> void:
	seed(99)
	_manager = get_parent().get_node("Zombies")
	_role = _player.role
	_people = CharacterData.all()
	while not _manager.is_ready_to_spawn():
		await get_tree().physics_frame
	await _wait(0.4)
	_spot = _player.global_position
	_test_data()
	_check(_role.data == null and _role.mult(&"gun_damage") == 1.0 and not $"../HUD/SkillBar".visible, "as nobody in particular nothing changes")
	if argument in ["", "guns"]:
		await _test_moist()
		await _test_levels()
	if argument in ["", "build"]:
		await _test_bunny()
		await _test_old_man()
	if argument in ["", "sneak"]:
		await _test_bd()
		await _test_screens()
	if argument in ["", "new"]:
		await _test_rage()
		await _test_affy()
		await _test_bd_and_rick()
		await _test_tdog()
	if argument in ["", "extra"]:
		await _test_new_skills()
		await _test_boons()
	if argument in ["", "lapper"]:
		await _test_lapper()
	if argument in ["", "legends"]:
		await _test_legends()


func _become(id: String) -> void:
	_manager.despawn_all()
	_player.global_position = _spot
	_player.velocity = Vector3.ZERO
	_role.owned.clear()
	_role.level = 1
	_role.xp = 0
	_role.points = 0
	_role.legends.clear()
	_player.boons.load_state({})
	_player.health.max_health = 100.0
	_player.stats.max_stamina = 300.0
	for fire in _player.get_parent().get_children().filter(func(n: Node) -> bool: return n is FirePool):
		fire.queue_free()
	_role.data = null             # so that the base values are taken again
	_role.choose(CharacterData.find(StringName(id)))
	_player.camera_rig.yaw = 0.0
	_player.camera_rig.pitch = 0.0
	await _wait(0.7)


func _grant(ids: Array) -> void:
	_role.owned.assign(ids)
	_role._recompute()


func _spawn(offset: Vector3, hunting := false, data := WALKER) -> Zombie:
	var z := _manager.spawn(data, _spot + offset, hunting)
	z.change_state(&"chase" if hunting else &"idle")
	return z


func _test_data() -> void:
	var problems: Array[String] = []
	var skills := {}
	for c in _people:
		if c.passives.size() != 2 or c.skills.size() != 4 or c.perks.size() != 21 or c.portrait == null or c.tagline == "" or c.known_for() == null:
			problems.append("%s is incomplete" % c.id)
		if not NpcData.all().has(c.looks) or c.looks.id != c.id:
			problems.append("%s looks like somebody else" % c.id)
		var ids := {}
		var stats := PlayerRole.STATS.duplicate()
		var all_modifiers: Array[Dictionary] = []
		for s in c.skills:
			for end: String in ["_time", "_power", "_reach", "_rest", "_count"]:
				stats.append(StringName(s.id + end))
			if s.effect == null or s.cooldown < s.duration or s.cooldown > PlayerRole.LONGEST_REST or s.cooldown < 4.0 or not skills.get_or_add(s.id, c.id) == c.id:
				problems.append("%s skill" % s.id)
			all_modifiers.append(s.modifiers)
		for p: PerkData in c.passives + c.perks:
			if ids.has(p.id) or p.description == "" or (p.modifiers.is_empty() and p.habit == null):
				problems.append("%s perk" % p.id)
			ids[p.id] = true
			all_modifiers.append(p.modifiers)
		for m in all_modifiers:
			for stat: StringName in m:
				if not stats.has(stat):
					problems.append("unknown stat %s" % stat)
		for x: Resource in c.passives + c.perks + c.skills:
			if not ResourceLoader.exists("res://assets/ui/glyphs/%s.png" % x.icon):
				problems.append("no picture %s" % x.icon)
		for id: StringName in c.kit:
			if Items.get_item(id) == null:
				problems.append("%s kit" % id)
	_check(_people.size() == 8 and problems.is_empty(), "8 characters with complete data %s" % [problems])
	_check(CharacterData.find(&"gunner").id == &"moist" and CharacterData.find(&"drifter").id == &"bd" and CharacterData.find(&"nobody") == null, "old saves find the new characters")


# ---------------------------------------------------------------- one at a time

func _test_moist() -> void:
	await _become("moist")
	var w := _player.weapons
	_check(w.current != null and w.current.id == &"rifle" and _player.inventory.count(&"rifle_ammo") == 240, "Big Moist starts with a rifle and 240 rounds")
	_check(_people.all(func(c: CharacterData) -> bool: return c.kit.size() == 4 and c.kit[&"bandage"] == 3 and c.kit[&"medkit"] == 1), "everybody starts with one gun, ammo, 3 bandages and a med kit")
	_check(is_equal_approx(w.reload_time(), w.current.reload_time / 1.25), "Big Moist reloads 25% faster")
	_check(is_equal_approx(_role.mult(&"spread"), 0.8), "Big Moist has 20% less spread")
	await _tap("skill_1")
	_check(_role.active_ratio(0) > 0.9 and _role.cooldown_left(0) > 17.0, "G starts Cheat Codes")
	var before := w.get_mag()
	w._fire()
	_check(w.get_mag() == before and is_equal_approx(w._cooldown, w.current.fire_interval() / 1.35), "Cheat Codes: free, faster shots")
	_check(not _role.use(0), "a skill on cooldown can't be used")
	await _wait(8.2)
	_check(_role.active_ratio(0) == 0.0 and _role.mult(&"fire_rate") == 1.0, "Cheat Codes ends after 8 seconds")
	w._fire()
	_check(w.get_mag() == before - 1, "shots use ammo again")

	var crowd: Array[Zombie] = []
	for i in 5:
		crowd.append(_spawn(Vector3(-1.6 + i * 0.8, 0, -9.5)))
		crowd[i].freeze(3.0)          # or they run past it before it goes off
	var health := _player.health.health
	_player.camera_rig.pitch = deg_to_rad(-6.0)
	await _tap("skill_2")
	await _wait(2.2)
	var dead := crowd.filter(func(z: Zombie) -> bool: return not z.is_alive()).size()
	_check(dead >= 3, "a grenade into a group kills most of it (%d of 5)" % dead)
	_check(_player.health.health == health and get_tree().get_nodes_in_group("player").size() == 1, "the grenade doesn't hurt the player")
	_check(_role.xp >= dead * 10, "kills with skills give experience (%d)" % _role.xp)

	_grant([&"clean_kills", &"headhunter", &"hollow_points", &"packed_tight", &"cant_stop"])
	w._stack.rounds = 10
	_role.on_hit(DamageInfo.Type.BULLET, true, true)
	_check(w.get_mag() == 12, "Clean Kills refunds 2 rounds")
	_check(is_equal_approx(_role.duration(_role.data.skills[0]), 12.0) and is_equal_approx(_role.power(_role.data.skills[1]), 238.0), "perks make skills stronger")
	var z := _spawn(Vector3(0, 0, -5))
	await _wait(0.2)
	var hitbox: Hitbox = z.find_children("*", "Hitbox", true, false).filter(func(h: Hitbox) -> bool: return h.is_head)[0]
	z.health.max_health = 1000.0
	z.health.reset()
	w._apply_hit({"position": hitbox.global_position, "normal": Vector3.BACK, "collider": hitbox}, Vector3.FORWARD, 10.0, DamageInfo.Type.BULLET)
	_check(is_equal_approx(1000.0 - z.health.health, 10.0 * w.current.headshot_multiplier * 1.3), "Headhunter: headshots do 30% more")


func _test_bunny() -> void:
	await _become("bunny")
	_check(_player.health.max_health == 175.0 and _player.health.health == 175.0, "Big Bunny Bar has 175 health")
	_player.health.take_damage(DamageInfo.create(50.0, DamageInfo.Type.ZOMBIE, _spot, Vector3.BACK, null))
	_check(absf(_player.health.health - 137.5) < 0.1, "and takes 25% less damage")
	_check(_player.weapons.current.id == &"shotgun" and _player.inventory.count(&"sledge") == 0, "she starts with a shotgun")
	var ring: Array[Zombie] = []
	for i in 6:
		ring.append(_spawn(Vector3(0, 0, -4.6).rotated(Vector3.UP, i * TAU / 6.0)))
	var far := _spawn(Vector3(0, 0, -9))
	ring[0].health.max_health = 1000.0       # this one survives, to be thrown
	ring[0].health.reset()
	var start := ring[0].health.health
	var hers := _player.health.health
	_check(_role.use(0), "Thump works")
	_check(ring.all(func(z: Zombie) -> bool: return z.health.health < start and (z.state_id == &"stagger" or not z.is_alive())), "Thump hurts and staggers everyone within 7 m")
	_check(_player.health.health >= hers + 24.0, "and gives her health for each (%.0f)" % (_player.health.health - hers))
	_check(far.health.health == far.health.max_health, "the slam doesn't reach 9 m")
	await _wait(0.4)
	_check(ring[0].global_position.distance_to(_spot) > 5.0, "the slam throws zombies back (%.1f m)" % ring[0].global_position.distance_to(_spot))
	_manager.despawn_all()
	var hunters: Array[Zombie] = [_spawn(Vector3(1, 0, -14), true), _spawn(Vector3(-1, 0, -15), true)]
	_player.camera_rig.yaw = PI
	_check(_role.use(1), "Bait Bunny hops out")
	await _wait(2.6)
	_check(hunters.all(func(z: Zombie) -> bool: return z.state_id == &"investigate"), "and the hunters want it more than her (%s)" % [hunters.map(func(z: Zombie) -> StringName: return z.state_id)])
	for n in _player.get_parent().get_children():
		if n is Throwable:
			var fan := _manager.spawn(WALKER, n.global_position + Vector3(0.8, 0, 0))
			n.time_left = 0.05
			await _wait(0.3)
			_check(not fan.is_alive(), "what the rabbit leaves behind goes off")
	_manager.despawn_all()
	_grant([&"too_stubborn", &"wide_arc", &"iron_gut"])
	_player.health.take_damage(DamageInfo.create(900.0, DamageInfo.Type.ZOMBIE, _spot, Vector3.BACK, null))
	_check(_player.health.health == 30.0 and not _player.health.is_dead(), "Too Stubborn to Die refuses one death")
	_check(_role._refuse_death() == 0.0, "but only once a day")
	Events.day_started.emit(2)
	_check(_role._refuse_death() == 30.0, "and works again after dawn")


func _test_old_man() -> void:
	await _become("old_man")
	var recipe: RecipeData = Items.recipes[0]
	_player.crafter.queue.append(recipe)
	_check(is_equal_approx(_player.crafter._craft_time(), recipe.craft_time / 1.75), "This Old Man crafts 75% faster")
	_player.crafter.cancel_all()
	var root := get_tree().get_first_node_in_group("structure_root")
	var wall := Structure.spawn(root, Items.get_item(&"wood_wall").structure, Transform3D(Basis.IDENTITY, _spot + Vector3(0, 0, -4)))
	wall.strengthen(_role)
	_check(is_equal_approx(wall.health.max_health, wall.data.max_health * 1.4) and wall._repair_cost == maxi(1, roundi(wall.data.repair_amount * 0.5)), "buildings are tougher and cheaper to repair")

	_player.camera_rig.yaw = PI
	await _wait(0.1)
	_check(_role.use(0), "the sentry gun can be set up")
	var gun := get_tree().get_first_node_in_group("sentry") as SentryGun
	_check(gun != null and is_equal_approx(gun.damage, 20.0 * 1.4), "and does 40% more damage")
	var victims: Array[Zombie] = [_spawn(Vector3(0.6, 0, 9)), _spawn(Vector3(-0.8, 0, 10))]
	await _wait(5.0)
	_check(gun != null and victims.all(func(z: Zombie) -> bool: return not z.is_alive()), "the sentry gun kills zombies by itself")
	gun.time_left = 0.0
	await _wait(1.6)
	_check(not is_instance_valid(gun), "the sentry gun packs up when its battery is empty")

	wall.health.take_damage(DamageInfo.create(wall.health.max_health * 0.7, DamageInfo.Type.ZOMBIE, wall.global_position, Vector3.BACK, null))
	var z := _spawn(Vector3(0, 0, -5.2))
	var before := z.health.health
	_check(_role.use(1) and is_equal_approx(wall.health_ratio(), 0.7), "Live Wire repairs nearby buildings")
	_check(z.health.health < before and z.state_id == &"stagger", "Live Wire shocks zombies at the wall")
	wall.take_away()
	_role._cooldown[1] = 0.0
	await _wait(0.1)
	_check(not _role.use(1) and _role.cooldown_left(1) == 0.0, "Live Wire isn't wasted when nothing is built")

	_grant([&"pack_frame", &"strip_it_down", &"nasty_spikes", &"waste_nothing"])
	_check(_player.inventory.max_weight == _player.carry_weight + 12.0, "Pack Frame: 12 kg more")
	var box := get_tree().get_first_node_in_group("loot_container") as LootContainer
	var extra := box._role_finds(_role)
	_check(extra.size() == 2 and extra[0].item.id == &"scrap", "Strip It Down adds scrap and wood")
	var spikes := Structure.spawn(root, Items.get_item(&"spikes").structure, Transform3D(Basis.IDENTITY, _spot + Vector3(4, 0, 0))) as SpikeStructure
	spikes.strengthen(_role)
	_check(is_equal_approx(spikes._damage, spikes.data.spike_damage * 1.6), "Nasty Spikes do 60% more")
	spikes.take_away()


func _test_bd() -> void:
	await _become("bd")
	_check(is_equal_approx(_manager.visibility(), 0.7) and is_equal_approx(_role.mult(&"noise"), 0.5), "BD is harder to see and hear")
	var hunters: Array[Zombie] = [_spawn(Vector3(1, 0, -9), true), _spawn(Vector3(-1, 0, -10), true)]
	await _wait(0.5)
	_check(hunters.all(func(z: Zombie) -> bool: return z.state_id == &"chase"), "zombies hunt the player")
	_check(_role.use(1) and _role.hidden, "Never Here works")
	await _wait(0.3)
	_player.global_position = _spot + Vector3(9, 0, 9)
	_player.reset_physics_interpolation()
	await _wait(3.0)
	_check(hunters.all(func(z: Zombie) -> bool: return z.is_unaware() and not z.can_see_player), "every zombie loses a vanished player (%s)" % [hunters.map(func(z: Zombie) -> StringName: return z.state_id)])
	_check(is_equal_approx(_role.ambush_mult(hunters[0]), 1.5), "Behind You: 50% more damage to the unaware")
	_grant([&"assassin", &"night_owl"])
	_check(is_equal_approx(_role.ambush_mult(hunters[0]), 2.25) and _role.mult(&"gun_damage") == 1.0, "Without Blinking adds 75%, Never Sleeps waits for the night")
	_player.weapons._fire()
	_check(not _role.hidden and _role.active_ratio(1) == 0.0, "shooting ends Never Here")
	await _wait(0.8)
	_check(hunters.all(func(z: Zombie) -> bool: return z.state_id == &"chase"), "the horde picks up the trail again")

	await _become("affy")
	_grant([&"party_popper"])
	hunters = [_spawn(Vector3(1, 0, 11), true), _spawn(Vector3(-1, 0, 12), true)]
	_player.camera_rig.pitch = 0.0
	_player.camera_rig.yaw = 0.0
	await _wait(0.3)
	await _tap("skill_2")
	await _wait(2.6)
	_check(hunters.all(func(z: Zombie) -> bool: return z.state_id == &"investigate" and z.last_known.distance_to(_spot) > 5.0), "the noisemaker draws hunters away (%s)" % [hunters.map(func(z: Zombie) -> StringName: return z.state_id)])
	var gadget: Throwable = null
	for n in _player.get_parent().get_children():
		if n is Throwable:
			gadget = n
	var bait := _manager.spawn(WALKER, gadget.global_position + Vector3(0.8, 0, 0))
	gadget.time_left = 0.05
	await _wait(0.3)
	_check(not bait.is_alive(), "Party Popper explodes at the end")


func _test_levels() -> void:
	await _become("moist")
	var perks := _role.data.perks
	_check(_role.points == 1, "everybody starts with one perk to pick")
	_role.points = 0
	_check(_role.perk_problem(perks[0]) != "" and not _role.take_perk(perks[0]), "no perk without a level")
	_role.add_xp(_role.xp_needed())
	_check(_role.level == 2 and _role.points == 1 and _role.xp == 0, "enough experience is level 2")
	_check(not _role.take_perk(perks[-1]), "later perks need earlier ones")
	_check(_role.take_perk(perks[0]) and is_equal_approx(_role.mult(&"gun_damage"), 1.15) and _role.points == 0, "picking a perk works at once")
	_check(not _role.take_perk(perks[0]), "a perk can't be bought twice")
	_role.add_xp(100000)
	_check(_role.level == PlayerRole.MAX_LEVEL and _role.points == perks.size() + PlayerRole.BASICS.perks.size() - 2, "the last level gives the last perk")     # one given away above
	for p: PerkData in perks + PlayerRole.BASICS.perks:
		_role.take_perk(p)
	_check(_role.owned.size() == perks.size() + PlayerRole.BASICS.perks.size() - 1 and _role.points == 0, "all but one perk can be owned in the end")
	_check(perks.size() == 21 and perks.slice(14).all(func(p: PerkData) -> bool: return p.needs >= 8), "the third row opens after eight perks")
	var z := _spawn(Vector3(0, 0, -6), false, TANK)
	z.health.take_damage(DamageInfo.create(9999.0, DamageInfo.Type.BULLET, z.global_position, Vector3.FORWARD, _player))
	_check(_role.level == PlayerRole.MAX_LEVEL and _role.xp == 0, "nothing breaks past the last level")


func _test_screens() -> void:
	await _become("old_man")
	var screen := get_parent().get_node("SkillScreen") as SkillScreen
	await _tap("skills")
	_check(screen.is_open() and _player.menu_open and not _player.has_control(), "K opens the skill screen")
	get_parent().get_node("InventoryScreen").open()
	_check(not get_parent().get_node("InventoryScreen").is_open(), "the backpack can't open on top of it")
	var cards := screen.find_children("*", "PerkCard", true, false).filter(func(c: PerkCard) -> bool: return not c.fixed)
	(cards[1] as PerkCard).pressed.emit()
	_check(cards.size() == 21 * 3 + 1 + 4 and _role.owned == [_role.data.perks[1].id], "clicking a card picks the perk")
	await _tap("skills")
	_check(not screen.is_open() and _player.has_control(), "K closes it")

	var select := get_parent().get_node("CharacterSelect")
	select.open(_player)
	_check(get_tree().paused and not GameState.running and select.find_children("*", "CharacterCard", true, false).size() == 8, "the choice shows 8 characters and holds the game")
	select._cards[3].grab_focus()
	select.start()
	await _wait(0.1)
	_check(_role.data.id == &"bd" and not get_tree().paused and GameState.running, "choosing somebody starts the run")


# ---------------------------------------------------------------- skills three and four

func _learn(id: String, slot := 0) -> void:
	_role.level = 10
	_role.equip(_role.skills[_role.skills.find_custom(func(s: SkillData) -> bool: return s.id == id)], slot)


func _crowd(count: int, distance: float, spread := 0.9) -> Array[Zombie]:
	_manager.despawn_all()
	var list: Array[Zombie] = []
	for i in count:
		list.append(_spawn(Vector3((i - (count - 1) * 0.5) * spread, 0, -distance)))
	return list


func _dead(list: Array[Zombie]) -> int:
	return list.filter(func(z: Zombie) -> bool: return not z.is_alive()).size()


func _test_new_skills() -> void:
	await _become("moist")
	_check(not _role.equip(_role.data.skills[2], 0), "the third skill is locked at first")
	_learn("dead_eye")
	_check(_role.skill_in(0).id == &"dead_eye" and _role.skill_in(1).id == &"frag", "a skill can be put on a key")
	_role.equip(_role.skill_in(0), 1)
	_check(_role.skill_in(0).id == &"frag" and _role.skill_in(1).id == &"dead_eye", "and trade places")
	var crowd := _crowd(5, 9.0)
	await _wait(0.2)
	_check(_role.use(1), "Aimbot finds targets")
	await _wait(1.0)
	_check(_dead(crowd) == 5, "Aimbot drops all five (%d)" % _dead(crowd))
	_learn("hot_rounds")
	_role.use(0)
	var z := _crowd(1, 5.0)[0]
	z.health.max_health = 500.0
	z.health.reset()
	_role.on_hit(DamageInfo.Type.BULLET, false, false, z, z.eye_position())
	await _wait(1.2)
	_check(z.health.health < 500.0, "Hot Rounds set zombies on fire")

	await _become("bunny")
	_learn("rush")
	crowd = _crowd(3, 4.0, 0.7)
	await _wait(0.2)
	_role.use(0)
	await _wait(0.9)
	_check(_player.global_position.distance_to(_spot) > 10.0 and _player.collision_mask & Layers.ZOMBIE, "Stampede goes through the crowd (%.1f m)" % _player.global_position.distance_to(_spot))
	_check(crowd.all(func(c: Zombie) -> bool: return not c.is_alive() or c.health.health < c.health.max_health), "and runs them over")
	_player.global_position = _spot
	_learn("war_cry", 1)
	await _wait(0.6)            # the charge is over
	crowd = _crowd(3, 6.0)
	_player.health.health = 50.0
	_role.use(1)
	_check(absf(_player.health.health - 130.0) < 0.2 and crowd.all(func(c: Zombie) -> bool: return c.is_frozen()), "Last Call heals and freezes them")
	_check(is_equal_approx(_role.mult(&"gun_damage"), 1.5) and is_equal_approx(_player.health.damage_scale, 0.35), "and she hits harder and shrugs off more")

	await _become("old_man")
	_learn("mines")
	_manager.despawn_all()
	_role.use(0)
	await _wait(2.5)
	_check(get_tree().get_nodes_in_group("mine").size() == 3, "three mines lie there")
	var bait := _manager.spawn(WALKER, (get_tree().get_first_node_in_group("mine") as Node3D).global_position + Vector3(0.5, 0, 0))
	await _wait(0.6)
	_check(not bait.is_alive() and get_tree().get_nodes_in_group("mine").size() < 3, "a mine goes off under a zombie")
	_learn("plating", 1)
	_role.use(1)
	z = _crowd(1, 1.2)[0]
	var before := z.health.health
	_player.health.reset()
	_player.health.take_damage(DamageInfo.create(20.0, DamageInfo.Type.ZOMBIE, _spot, Vector3.BACK, z))
	await _wait(0.1)
	_check(_player.health.health == 90.0 and z.health.health <= before - 60.0, "Scrap Plating halves damage and hits back")

	for mine in get_tree().get_nodes_in_group("mine"):
		mine.queue_free()
	await _become("bd")
	_learn("step")
	crowd = _crowd(3, 4.0, 0.7)
	await _wait(0.2)
	_role.use(0)
	_check(_role.hidden, "Shadow Step hides the player")
	await _wait(0.8)
	_check(_player.global_position.distance_to(_spot) > 6.0 and _dead(crowd) == 0, "and passes through the crowd (%.1f m, %d dead)" % [_player.global_position.distance_to(_spot), _dead(crowd)])
	await _wait(1.6)
	_check(not _role.hidden, "for a moment")
	_player.global_position = _spot
	_learn("knives", 1)
	crowd = _crowd(5, 5.0, 0.6)
	await _wait(0.2)
	_role.use(1)
	_check(crowd.filter(func(c: Zombie) -> bool: return c.health.health < c.health.max_health).size() >= 4, "Kitchen Drawer hits the whole row")


# ---------------------------------------------------------------- what the story hands out

func _test_legends() -> void:
	var problems: Array[String] = []
	var ids := {}
	for x: Resource in PlayerRole.BASICS.perks + PlayerRole.LEGENDS.perks:
		for stat: StringName in x.modifiers:
			if not PlayerRole.STATS.has(stat):
				problems.append("%s: %s" % [x.id, stat])
	for x: Resource in (PlayerRole.BASICS.perks as Array) + (PlayerRole.LEGENDS.perks as Array) + (PlayerRole.LEGENDS.skills as Array):
		if ids.has(x.id) or x.description == "" or not ResourceLoader.exists("res://assets/ui/glyphs/%s.png" % x.icon):
			problems.append(x.id)
		ids[x.id] = true
		if x.deed != &"" and (Deed.text(x.deed) == "" or Deed.done(x.deed, get_tree())):
			problems.append(x.deed)
	for c in _people:
		for p in c.perks:
			if ids.has(p.id):
				problems.append("%s twice" % p.id)
	_check(ids.size() == 43 and problems.is_empty(), "21 perks for everybody and 22 legends with complete data %s" % [problems])
	var weight := PlayerRole.BASICS.perks.filter(func(p: PerkData) -> bool: return p.modifiers.has(&"carry"))
	_check(weight.size() >= 9, "%d of them are for carrying more" % weight.size())

	await _become("affy")
	var room := _player.inventory.max_weight
	_role.points = 1
	_check(_role.take_perk(PlayerRole.BASICS.perks[0]) and is_equal_approx(_player.inventory.max_weight, room + 10.0), "Big Pockets: 10 kg more")
	var legend := PlayerRole.LEGENDS.perks[1]
	_role.points = 1
	_check(not _role.take_perk(legend) and _role.perk_problem(legend).contains("night shift"), "a legend can't be bought (%s)" % _role.perk_problem(legend))
	var story := StoryLine.new()                # there is no town here
	story.automatic = false
	get_parent().add_child(story)
	var board := get_tree().get_first_node_in_group("job_board") as JobBoard
	_check(not _role.equip(PlayerRole.LEGENDS.skills[0], 0), "Air Mail is locked")
	story.step = 10
	story.favours.steps[&"rick"] = Favours.Step.DONE
	board.finished = 2
	await _wait(0.7)
	_check(_role.legends.size() == 12 and _role.legends.has(&"ricks_shoes") and _role.legends.has(&"odd_jobs") and not _role.legends.has(&"one_more_seat"), "the story, a favour and two jobs hand out %d" % _role.legends.size())
	_check(is_equal_approx(_player.inventory.max_weight, room + 40.0) and _role.mult(&"gun_damage") > 1.19, "and they work at once")
	_check(_role.equip(PlayerRole.LEGENDS.skills[0], 0) and _role.equip(PlayerRole.LEGENDS.skills[2], 1), "so do the skills")
	var state := _player.save_state()
	story.step = 0
	story.favours.steps.clear()
	board.finished = 0
	await _become("affy")
	_check(_role.legends.is_empty(), "a new run starts without")
	_player.load_state(state)
	_check(_role.legends.size() == 12 and _role.skill_in(0).id == &"air_mail", "a saved run keeps them")

	_player.camera_rig.yaw = 0.0
	_player.camera_rig.pitch = deg_to_rad(-9.0)
	_player.global_position = _spot
	_player.health.reset()
	var crowd := _crowd(7, 9.0, 1.1)
	await _wait(0.2)
	var before := _player.health.health
	_role._cooldown.fill(0.0)
	_check(_role.use(0) and is_equal_approx(_role.cooldown_left(0), 20.0), "Air Mail is on its way")
	await _wait(3.8)
	_check(_dead(crowd) >= 6 and _player.health.health >= before, "ten shells clear the street (%d of 7)" % _dead(crowd))
	crowd = _crowd(5, 8.0, 1.2)
	for z in crowd:
		z.health.max_health = 600.0
		z.health.reset()
	await _wait(0.2)
	_check(_role.use(1) and crowd.all(func(z: Zombie) -> bool: return z.is_frozen() and z.health.health < 600.0), "Dead Air stops all of them")
	_manager.despawn_all()
	_learn("junes_dose")
	_player.health.health = 20.0
	_role._cooldown.fill(0.0)
	_check(_role.use(0) and _player.health.health == _player.health.max_health and _role.mult(&"fire_rate") >= 1.3, "June's Last Dose")


# ---------------------------------------------------------------- finds after each night

func _test_boons() -> void:
	await _become("moist")
	_manager.despawn_all()
	GameState.running = true
	_role.points = 0
	var problems: Array[String] = []
	for b in BoonData.all():
		for stat: StringName in b.modifiers:
			if not PlayerRole.STATS.has(stat):
				problems.append("%s: %s" % [b.id, stat])
		for id: StringName in b.gifts:
			if not Items.has(id):
				problems.append("%s: %s" % [b.id, id])
		if b.description == "" or (b.modifiers.is_empty() and b.gifts.is_empty()) or not ResourceLoader.exists("res://assets/ui/glyphs/%s.png" % b.icon):
			problems.append(b.id)
	_check(BoonData.all().size() >= 35 and problems.is_empty(), "%d finds with complete data %s" % [BoonData.all().size(), problems])
	var boons := _player.boons
	var screen := get_parent().get_node("BoonScreen") as BoonScreen
	screen.automatic = false
	Events.wave_cleared.emit(1)
	Events.day_started.emit(2)
	_check(boons.hand.size() == 3 and boons.pending == [1], "a night survived offers three, once")
	await _wait(3.0)
	_check(screen.is_open() and get_tree().paused and screen.find_children("*", "BoonCard", true, false).size() == 3, "the choice opens and the game waits")
	var first := boons.hand.duplicate()
	_check(boons.reroll() and boons.hand != first and not boons.reroll(), "one swap per night")
	boons.hand[1] = BoonData.find(&"sharp_rounds")
	screen.pick(1)
	_check(not screen.is_open() and not get_tree().paused and is_equal_approx(_role.mult(&"gun_damage"), 1.12), "the pick works at once")
	boons.add(BoonData.find(&"sharp_rounds"))
	_check(is_equal_approx(_role.mult(&"gun_damage"), 1.24), "and stacks")
	var state := _player.save_state()
	boons.load_state({})
	_check(_role.mult(&"gun_damage") == 1.0, "a new run starts without")
	_player.load_state(state)
	_check(is_equal_approx(_role.mult(&"gun_damage"), 1.24), "a saved run keeps them")
	var common := 0
	for i in 60:
		common += boons.draw(true).filter(func(b: BoonData) -> bool: return b.rarity == BoonData.Rarity.COMMON).size()
	_check(common <= 2, "bosses leave something better")

	boons.load_state({"owned": {&"second_wind": 1}})
	_player.health.reset()
	_player.health.take_damage(DamageInfo.create(900.0, DamageInfo.Type.ZOMBIE, _spot, Vector3.BACK, null))
	_check(_player.health.health == 30.0 and boons.owned.is_empty(), "Second Wind saves a life and is used up")
	boons.load_state({"owned": {&"mercy": 1, &"red_harvest": 1}})
	var z := _crowd(1, 5.0)[0]
	z.health.health = z.health.max_health * 0.19
	_role.on_hit(DamageInfo.Type.BULLET, false, false, z, z.eye_position())
	_check(not z.is_alive(), "No Mercy finishes the weak")
	_role._recompute()
	boons.load_state({"owned": {&"storm_cloud": 2, &"chain_letter": 2}})
	var crowd := _crowd(5, 6.0)
	for i in 40:
		_role.on_hit(DamageInfo.Type.BULLET, false, false, crowd[2], crowd[2].eye_position())
	_check(crowd[1].health.health < crowd[1].health.max_health, "Storm Cloud arcs to others")
	boons.load_state({"owned": {&"loose_jacket": 3}})
	_player.health.reset()
	var missed := 0
	for i in 300:
		_player.health.health = 100.0
		_player.health.take_damage(DamageInfo.create(5.0, DamageInfo.Type.ZOMBIE, _spot, Vector3.BACK, null))
		missed += int(_player.health.health == 100.0)
	_check(missed > 55 and missed < 130, "Loose Jacket: %d of 300 attacks miss" % missed)
	boons.add(BoonData.find(&"long_gun"))
	_check(_player.inventory.count(&"sniper_parts") == 6, "gifts go into the backpack")
	screen.automatic = true


# ---------------------------------------------------------------- what only one of them can do

func _hurt(amount: float) -> void:
	_player.health.take_damage(DamageInfo.create(amount, DamageInfo.Type.ZOMBIE, _spot, Vector3.BACK, null))


func _test_rage() -> void:
	await _become("moist")
	var rage := _role.habit
	_check(rage != null and rage.ratio() == 0.0 and _role.mult(&"gun_damage") == 1.0, "Big Moist starts calm")
	_hurt(30.0)
	var half := rage.ratio()
	_check(half > 0.4 and half < 0.5 and not rage.active(), "getting hurt makes him angry (%.2f)" % half)
	Events.zombie_killed.emit(WALKER, false, _spot)
	_check(rage.ratio() > half, "so does killing")
	var close := _spawn(Vector3(0, 0, -2.5))
	_hurt(37.0)
	_check(rage.active() and is_equal_approx(_role.mult(&"gun_damage"), 1.5) and is_equal_approx(_player.health.damage_scale, 0.7), "a full meter is Only Child Rage")
	_check(close.state_id == &"stagger", "whoever stands close backs off")
	await _wait(5.0)
	_check(rage.active() and rage.ratio() < 0.55 and rage.ratio() > 0.4, "it burns down")
	_grant([&"rage_quit"])
	while rage.ratio() > 0.05:
		await get_tree().physics_frame
	close = _spawn(Vector3(0, 0, -3.0))      # now, or it may have strolled off by the time it matters
	await _wait(1.1)
	_check(not rage.active() and _role.mult(&"gun_damage") == 1.0 and not close.is_alive(), "and ends with Rage Quit")
	_role.data = null
	await _become("bunny")
	_check(_role.habit == null, "nobody else has a meter")


func _test_affy() -> void:
	await _become("affy")
	var recipe: RecipeData = Items.recipes[0]
	_player.crafter.queue.append(recipe)
	_check(is_equal_approx(_player.crafter._craft_time(), recipe.craft_time / 1.4), "Affy crafts 40% faster")
	_player.crafter.cancel_all()
	_check(is_equal_approx(_role.mult(&"haul"), 1.4) and _role.bonus(&"salvage") == 1.0, "and finds more in everything")
	var said: Array[String] = []
	Events.spoken.connect(func(_who: String, line: String, _t: float) -> void: said.append(line))
	var crowd := _crowd(4, 8.0, 0.8)
	_player.camera_rig.pitch = deg_to_rad(-8.0)
	await _wait(0.2)
	_check(_role.use(0) and said.size() == 1 and said[0].contains("GAS"), "he knows what's wrong with it")
	await _wait(3.5)
	_check(_dead(crowd) >= 3, "the gas can burns them (%d of 4)" % _dead(crowd))
	_player.camera_rig.pitch = 0.0
	_learn("burn_rubber")
	_manager.despawn_all()
	var fires := _count_fires()
	_role.use(0)
	await _wait(1.0)
	_check(_player.global_position.distance_to(_spot) > 7.0 and _count_fires() >= fires + 3, "Burn Rubber leaves %d fires" % (_count_fires() - fires))
	_player.global_position = _spot


func _count_fires() -> int:
	return _player.get_parent().get_children().filter(func(n: Node) -> bool: return n is FirePool).size()


func _test_bd_and_rick() -> void:
	await _become("bd")
	_check(not _role.use(0), "BD needs somebody to stare at")
	var crowd := _crowd(4, 9.0, 1.2)
	for z in crowd:
		z.change_state(&"chase")
	await _wait(0.4)
	_check(_role.use(0) and crowd.all(func(z: Zombie) -> bool: return z.is_frozen()), "the stare stops everyone in view")
	var before := crowd.map(func(z: Zombie) -> Vector3: return z.global_position)
	await _wait(3.0)
	var moved := 0.0
	for i in crowd.size():
		moved = maxf(moved, crowd[i].global_position.distance_to(before[i]))
	_check(moved < 0.15, "they stand still (%.2f m)" % moved)
	await _wait(4.5)
	_check(crowd.any(func(z: Zombie) -> bool: return z.global_position.distance_to(before[crowd.find(z)]) > 0.5), "and come again when it's over (%s)" % [crowd.map(func(z: Zombie) -> String: return "%s %.2f" % [z.state_id, z.global_position.distance_to(before[crowd.find(z)])])])

	var rests := {"jam": 13.0, "money_shot": 4.0, "side_step": 5.0, "the_suit": 16.0}
	_check(CharacterData.find(&"rick").skills.all(func(k: SkillData) -> bool: return is_equal_approx(k.cooldown, rests[String(k.id)])), "Rick's skills rest as long as they should")
	await _become("rick")
	crowd = _crowd(5, 4.0, 0.6)
	var walk := _role.mult(&"move_speed")
	_check(_role.use(0) and is_equal_approx(_role.mult(&"move_speed"), walk + 0.6) and _role.mult(&"sprint_cost") == 0.0, "Get Out the Jam: 60% faster, never tired")
	Input.action_press("move_forward")
	Input.action_press("sprint")
	var top := 0.0
	for i in 60:
		await get_tree().physics_frame
		top = maxf(top, _player.get_horizontal_speed())
	Input.action_release("sprint")
	Input.action_release("move_forward")
	_check(top > _player.sprint_speed * 1.6, "he is gone (%.1f m/s)" % top)
	_check(_player.global_position.z < _spot.z - 6.0 and crowd.filter(func(z: Zombie) -> bool: return not z.is_alive() or z.health.health < z.health.max_health).size() >= 2, "straight through the crowd (%.1f m)" % (_spot.z - _player.global_position.z))
	await _wait(6.6)
	_check(_player.collision_mask & Layers.ZOMBIE and is_equal_approx(_role.mult(&"move_speed"), walk), "until it ends")
	_player.global_position = _spot
	_player.camera_rig.yaw = 0.0
	_player.camera_rig.pitch = 0.0
	_learn("money_shot", 1)
	_manager.despawn_all()
	var wide: Array[Zombie] = []
	for at: Vector3 in [Vector3(-4.2, 0, -3.2), Vector3(4.6, 0, -3.2), Vector3(-8, 0, -9), Vector3(9, 0, -9), Vector3(0, 0, -14), Vector3(3, 0, -5)]:
		wide.append(_spawn(at))
	await _wait(0.5)
	wide[5].health.take_damage(DamageInfo.create(1.0, DamageInfo.Type.BULLET, wide[5].global_position, Vector3.FORWARD, null))
	_role.use(1)
	await _wait(1.2)
	_check(wide.all(func(z: Zombie) -> bool: return not z.is_alive()), "Money Shot gets everybody in the picture, out to its edges (%d of 6)" % _dead(wide))
	_learn("the_suit", 1)
	crowd = _crowd(3, 6.0)
	_role.use(1)
	_check(crowd.all(func(z: Zombie) -> bool: return z.state_id == &"stagger"), "they look at the suit")


## Everything about him that nobody else has: hacking, the drone, the firewall and taking it all back.
func _test_lapper() -> void:
	await _become("lapper")
	_check(is_equal_approx(_role.mult(&"turret_damage"), 1.3) and _role.habit.ratio() == 0.0, "Lapper is good with machines, and alone")
	_player.health.invulnerable = true
	var crowd := _crowd(6, 9.0)
	await _wait(0.2)
	_check(_role.use(0), "Root Access")
	var ours := crowd.filter(func(z: Zombie) -> bool: return z.is_hacked())
	_check(ours.size() == 2 and ours.all(func(z: Zombie) -> bool: return z.find_children("*", "HackMark", true, false).size() == 1), "two of them change sides, for everybody to see")
	var mine: Zombie = ours[0]
	var full := mine.health.health
	mine.health.take_damage(DamageInfo.create(50.0, DamageInfo.Type.BULLET, mine.eye_position(), Vector3.FORWARD, _player))
	mine.stagger()
	mine.freeze(1.0)
	_check(mine.health.health == full and mine.is_hacked(), "nothing he does hurts or stops them")
	await _wait(1.0)
	_check(_role.habit.crew == 2 and _role.mult(&"gun_damage") > 1.11, "they count as his team")
	await _wait(4.0)
	var others := crowd.filter(func(z: Zombie) -> bool: return not ours.has(z)) as Array[Zombie]
	_check(others.any(func(z: Zombie) -> bool: return not z.is_alive() or z.health.health < z.health.max_health), "and they go for the others (%d of 4 dead)" % _dead(others))
	var last := _spawn(Vector3(6, 0, -6))
	last.freeze(20.0)
	last.global_position = mine.global_position + Vector3(1.2, 0, 0)
	mine.hacked = 0.05
	var before := last.health.health
	await _wait(0.4)
	_check(not mine.is_alive() and last.health.health < before, "then they crash, and hurt whoever is near")
	await _wait(6.5)
	_check(ours.all(func(z: Zombie) -> bool: return not z.is_alive()) and _manager.alive_zombies().all(func(z: Zombie) -> bool: return not z.is_hacked()), "all of them")
	var boss := _manager.spawn(load("res://resources/zombies/foreman.tres"), _spot + Vector3(0, 0, -8), false)
	boss.hack(5.0, 10.0, 10.0)
	_check(not boss.is_hacked(), "the Foreman has a better password")
	_role._cooldown.fill(0.0)
	_manager.despawn_all()
	_check(not _role.use(0), "and thin air can't be hacked")

	# The drone
	crowd = _crowd(5, 9.0, 1.6)
	for z in crowd:
		z.freeze(20.0)
	await _wait(0.2)
	_check(_role.use(1), "Help Desk")
	var drones := get_tree().get_nodes_in_group("drone")
	_check(drones.size() == 1, "a drone goes up")
	var far := crowd[4]
	_role.on_hit(DamageInfo.Type.BULLET, false, false, far, far.eye_position())
	await _wait(1.4)
	_check(far.health.health < far.health.max_health or not far.is_alive(), "and shoots at what he shot at")
	await _wait(7.0)
	_check(_dead(crowd) >= 2, "then at the others (%d of 5)" % _dead(crowd))
	_player.global_position = _spot + Vector3(5, 0, 4)
	_player.reset_physics_interpolation()
	await _wait(1.5)
	_check((drones[0] as Node3D).global_position.distance_to(_player.global_position) < 4.0, "it stays with him")
	_role._cooldown.fill(0.0)
	_role.use(1)
	_check(get_tree().get_nodes_in_group("drone").size() == 1, "a new one takes over from the old")
	(get_tree().get_first_node_in_group("drone") as Drone).recall()
	await _wait(1.0)
	_player.global_position = _spot
	_player.reset_physics_interpolation()

	# The firewall
	_learn("firewall")
	_role.equipped[1] = 3
	_role._cooldown.fill(0.0)
	_player.health.invulnerable = false
	_player.health.reset()
	_manager.despawn_all()
	_check(_role.use(0), "Firewall")
	var wall := get_tree().get_first_node_in_group("firewall") as Firewall
	crowd.clear()
	for i in 6:
		crowd.append(_spawn(Vector3(-2.0 + i * 0.8, 0, -9), true, TANK if i == 0 else WALKER))
	await _wait(5.0)
	var through := crowd.filter(func(z: Zombie) -> bool: return z.is_alive() and z.global_position.z > wall.global_position.z)
	_check(through.is_empty() and _player.health.health == _player.health.max_health, "nobody gets through (%d did)" % through.size())
	_check(crowd.any(func(z: Zombie) -> bool: return z.health.health < z.health.max_health), "and it burns to try")
	var shot := get_world_3d_of(_player).direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_spot + Vector3.UP, _spot + Vector3(0, 1, -5), Layers.SHOT_MASK))
	_check(shot.is_empty() or shot.collider != wall, "bullets do")
	_player.global_position = wall.global_position + Vector3(0, 0.05, 1.0)
	_manager.despawn_all()
	_player.velocity = Vector3.ZERO
	Input.action_press("move_forward")
	await _wait(0.8)
	Input.action_release("move_forward")
	_check(_player.global_position.z < wall.global_position.z - 0.3, "and so does he")
	await _wait(4.0)
	_check(get_tree().get_nodes_in_group("firewall").is_empty(), "after a while it is gone")

	# Ctrl+Z
	_player.global_position = _spot
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	_learn("undo")
	_role._cooldown.fill(0.0)
	await _wait(5.2)
	_player.weapons._stack.rounds = _player.weapons.current.mag_size
	await _wait(0.3)
	_hurt(60.0)
	_player.weapons._stack.rounds = 2
	Input.action_press("move_back")
	await _wait(1.6)
	Input.action_release("move_back")
	var moved := _player.global_position.distance_to(_spot)
	crowd = []
	for i in 3:
		crowd.append(_manager.spawn(WALKER, _player.global_position + Vector3(-1.5 + i * 1.5, 0, 1.6), false))
	_check(moved > 3.0 and _player.health.health < _player.health.max_health - 20.0, "in trouble, %.1f m from where he was" % moved)
	_check(_role.use(0), "Ctrl+Z")
	await _wait(0.1)
	_check(_player.global_position.distance_to(_spot) < 0.7, "he is back (%.2f m off)" % _player.global_position.distance_to(_spot))
	_check(_player.health.health > _player.health.max_health - 1.0 and _player.weapons.get_mag() > 2, "in one piece, with his rounds")
	_check(crowd.all(func(z: Zombie) -> bool: return z.health.health < z.health.max_health), "and they got the error message")
	_role._cooldown.fill(0.0)
	await _wait(1.0)
	_check(_role.use(0) and _player.global_position.distance_to(_spot) < 0.7, "standing still it works, too")
	_manager.despawn_all()


func get_world_3d_of(n: Node3D) -> World3D:
	return n.get_world_3d()


func _test_tdog() -> void:
	await _become("tdog")
	var bag := _player.inventory
	_check(bag.max_weight == _player.carry_weight + 25.0, "TDOG carries 25 kg more")
	var scrap := Items.get_item(&"scrap")
	bag.clear()
	bag.add(Items.stack(&"scrap", scrap.max_stack + 10))
	_check(bag.slots.filter(func(s: ItemStack) -> bool: return s != null).size() == 1, "and stacks higher")
	_check(bag.stack_limit(Items.get_item(&"rifle")) == 1, "but not rifles")
	var box := Inventory.new(8)
	var from := bag.slots.find_custom(func(s: ItemStack) -> bool: return s != null)
	bag.transfer(from, box)
	_check(box.count(&"scrap") == scrap.max_stack + 10 and box.slots.all(func(s: ItemStack) -> bool: return s == null or s.count <= scrap.max_stack), "boxes split a tall stack again")
	_hurt(80.0)
	var hungry := _player.needs.food
	var hp := _player.health.health
	_role.use(0)
	_check(absf(_player.health.health - minf(hp + 80.0, _player.health.max_health)) < 0.2 and _player.needs.food > hungry, "Order Up feeds and heals")
	_check(is_equal_approx(_role.mult(&"gun_damage"), 1.5) and _role.bonus(&"regen") == 3.0, "and puts hair on his chest")
	_learn("grease_fire", 1)
	var crowd := _crowd(4, 2.6, 0.8)
	hp = _player.health.health
	_role.use(1)
	await _wait(2.5)
	_check(_dead(crowd) >= 3 and _player.health.health >= hp - 30.0, "Grease Fire burns them, not him (%d of 4)" % _dead(crowd))
	_role._cooldown.fill(0.0)
	_role.use(1)
	await _wait(0.1)
	_check(_player.get_parent().get_children().filter(func(n: Node) -> bool: return n is FirePool and n._follow == _player).size() == 1, "a second Grease Fire takes the place of the first")
	var ring: FirePool = _player.get_parent().get_children().filter(func(n: Node) -> bool: return n is FirePool)[-1]
	_player.global_position = _spot + Vector3(6, 0, 0)
	_player.reset_physics_interpolation()
	await _wait(0.2)
	_check(ring.global_position.distance_to(_player.global_position) < 0.6, "and the fire walks along with him")
	_player.global_position = _spot
	_player.reset_physics_interpolation()
	ring.queue_free()

	_manager.despawn_all()
	_learn("potato")
	crowd = _crowd(5, 10.0, 1.4)
	_player.camera_rig.pitch = deg_to_rad(-6.0)
	await _wait(0.2)
	_role.use(0)
	_check(_player.get_parent().get_children().filter(func(n: Node) -> bool: return n is Throwable).size() == 3, "three hot potatoes")
	await _wait(4.0)
	_check(_dead(crowd) >= 4, "that clear the road (%d of 5)" % _dead(crowd))
	_player.camera_rig.pitch = 0.0

	_manager.despawn_all()
	for n in _player.get_parent().get_children():        # the potatoes left the street burning
		if n is FirePool:
			n.queue_free()
	_learn("smoker", 1)
	_check(_role.use(1), "The Smoker is set down")
	crowd.clear()
	for i in 6:
		crowd.append(_spawn(Vector3(-5.0 + i * 2.0, 0, -13), true))
	await _wait(1.5)
	_check(crowd.filter(func(z: Zombie) -> bool: return z.state_id == &"investigate").size() >= 5, "and they all want ribs")
	await _wait(9.5)
	_check(_dead(crowd) >= 5, "which is the last thing they want (%d of 6)" % _dead(crowd))

	_manager.despawn_all()
	_player.health.health = 50.0
	_player.inventory.add(Items.stack(&"rifle", 1))
	_player.weapons.equip(_player.inventory.slots.find_custom(func(s: ItemStack) -> bool: return s != null and s.item.id == &"rifle"))
	await _wait(1.0)
	_player.weapons._stack.rounds = 3
	_role.habit._kills = 0.0
	for i in 10:
		Events.zombie_killed.emit(WALKER, false, Vector3.ZERO)
	_check(absf(_player.health.health - 75.0) < 4.0 and _player.weapons._stack.rounds == _player.weapons.current.mag_size, "the tenth kill is a Second Plate (%.0f health)" % _player.health.health)
