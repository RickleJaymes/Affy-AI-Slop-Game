## Automated test of the playable characters: data, passives, every skill, levels, perks and the screens.
## Run: godot --headless --fixed-fps 60 --path . -- --character-test[=data|one|two|three|four]   (exit code 0 = pass)
extends "res://tools/test_base.gd"

const WALKER := preload("res://resources/zombies/walker.tres")
const TANK := preload("res://resources/zombies/tank.tres")

var _pieces := 0.0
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
	if argument in ["", "data"]:
		_test_data()
		await _test_levels()
		await _test_screens()
		await _test_legends()
		await _test_lessons()
	if argument in ["", "one"]:
		await _test_affy()
		await _test_moist()
	if argument in ["", "two"]:
		await _test_old_man()
		await _test_bunny()
	if argument in ["", "three"]:
		await _test_tdog()
		await _test_rick()
	if argument in ["", "four"]:
		await _test_bd()
		await _test_lapper()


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
	_player.wounds.load_state({})
	_player.health.max_health = 100.0      # after the wounds, which count the last one's bonus once more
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


## Uses a skill at once, whatever the level.
func _use(id: String, slot := 0) -> bool:
	_role.level = 10
	var index := _role.skills.find_custom(func(s: SkillData) -> bool: return s.id == id)
	_role.equip(_role.skills[index], slot)
	_role._cooldown[index] = 0.0
	return _role.use(slot)


func _skill(id: String) -> SkillData:
	return _role.skills[_role.skills.find_custom(func(s: SkillData) -> bool: return s.id == id)]


func _crowd(count: int, distance: float, spread := 0.9, hunting := false) -> Array[Zombie]:
	_manager.despawn_all()
	var list: Array[Zombie] = []
	for i in count:
		list.append(_spawn(Vector3((i - (count - 1) * 0.5) * spread, 0, -distance), hunting))
	return list


func _dead(list: Array[Zombie]) -> int:
	return list.filter(func(z: Zombie) -> bool: return not z.is_alive()).size()


func _states(list: Array[Zombie]) -> Array:
	return list.map(func(z: Zombie) -> StringName: return z.state_id)


func _hurt(amount: float) -> void:
	_player.health.take_damage(DamageInfo.create(amount, DamageInfo.Type.ZOMBIE, _spot, Vector3.BACK, null))


func _gadgets() -> Array:
	return _player.get_parent().get_children().filter(func(n: Node) -> bool: return n is Throwable and not n.is_queued_for_deletion())


func _hold(id: StringName) -> void:
	_player.weapons.unequip()
	_player.inventory.slots[0] = Items.stack(id)
	if Items.get_item(id).weapon.ammo_type:
		_player.inventory.add(Items.stack(Items.get_item(id).weapon.ammo_type, 12))
		_player.inventory.slots[0].rounds = Items.get_item(id).weapon.mag_size
	_player.weapons.equip(0)
	await _wait(0.8)


# ---------------------------------------------------------------- data, levels and screens

func _test_data() -> void:
	_check(_role.data == null and _role.mult(&"gun_damage") == 1.0 and not $"../HUD/SkillBar".visible, "as nobody in particular nothing changes")
	var problems: Array[String] = []
	var ids := {}
	var skill_stats := {}
	for s: SkillData in _people.reduce(func(all: Array, c: CharacterData) -> Array: return all + c.skills, []) + (PlayerRole.LEGENDS.skills as Array):
		for end in ["time", "power", "reach", "rest", "count"]:
			skill_stats[StringName("%s_%s" % [s.id, end])] = true
		if ids.has(s.id) or s.description == "" or s.effect == null or not ResourceLoader.exists("res://assets/ui/glyphs/%s.png" % s.icon):
			problems.append("skill %s" % s.id)
		if s.cooldown < 20.0 or s.cooldown > PlayerRole.LONGEST_REST:
			problems.append("%s comes back after %.0f s" % [s.id, s.cooldown])
		ids[s.id] = true
	var everything: Array = (PlayerRole.BASICS.perks as Array) + (PlayerRole.LEGENDS.perks as Array)
	for c in _people:
		if c.passives.size() != 2 or c.skills.size() != 4 or c.perks.size() != 14 or c.portrait == null or c.tagline == "" or c.known_for() == null:
			problems.append("%s is incomplete" % c.id)
		if not NpcData.all().has(c.looks) or c.looks.id != c.id:
			problems.append("%s looks like somebody else" % c.id)
		if c.skills.filter(func(s: SkillData) -> bool: return s.level <= 1).size() != 2:
			problems.append("%s can't use two skills at first" % c.id)
		everything += c.passives + c.perks
	for p: PerkData in everything:
		if ids.has(p.id) or p.description == "" or p.modifiers.is_empty() or not ResourceLoader.exists("res://assets/ui/glyphs/%s.png" % p.icon):
			problems.append(p.id)
		ids[p.id] = true
		for stat: StringName in p.modifiers:
			if not PlayerRole.STATS.has(stat) and not skill_stats.has(stat):
				problems.append("%s: %s" % [p.id, stat])
		if p.deed != &"" and Deed.text(p.deed) == "":
			problems.append(p.deed)
	_check(_people.size() == 8 and problems.is_empty(), "8 characters, %d perks and skills with complete data %s" % [ids.size(), problems])


func _test_levels() -> void:
	await _become("moist")
	var kit := {}
	for s in _player.inventory.slots:
		if s:
			kit[s.item.id] = s.count
	_check(kit == {&"bandage": 1} and _player.weapons.current == null, "everybody starts with one bandage and nothing else %s" % kit)
	var perks := _role.data.perks
	_check(_role.points == 1, "and one perk to pick")
	_role.points = 0
	_check(_role.perk_problem(perks[0]) != "" and not _role.take_perk(perks[0]), "no perk without a level")
	_role.add_xp(_role.xp_needed())
	_check(_role.level == 2 and _role.points == 1 and _role.xp == 0, "enough experience is level 2")
	_check(not _role.take_perk(perks[-1]), "later perks need earlier ones")
	_check(_role.take_perk(perks[3]) and is_equal_approx(_player.health.max_health, 125.0) and _role.points == 0, "picking a perk works at once")
	_check(not _role.take_perk(perks[3]), "a perk can't be bought twice")
	_role.add_xp(1000000)
	var all: Array = (perks as Array) + PlayerRole.BASICS.perks
	_check(_role.level == PlayerRole.MAX_LEVEL and _role.points == PlayerRole.points_by(PlayerRole.MAX_LEVEL) - 2 and _role.points <= all.size(), "%d perks by the last level, of %d" % [_role.points + 2, all.size()])
	for p: PerkData in all:
		_role.take_perk(p)
	_check(_role.points == 0, "all of them can be spent")
	var z := _spawn(Vector3(0, 0, -6), false, TANK)
	z.health.take_damage(DamageInfo.create(99999.0, DamageInfo.Type.BULLET, z.global_position, Vector3.FORWARD, _player))
	_check(_role.level == PlayerRole.MAX_LEVEL and _role.xp == 0, "nothing breaks past the last level")
	await _become("moist")
	_check(not _role.equip(_role.data.skills[2], 0), "the third skill is locked at first")
	_role.level = _role.data.skills[2].level
	_check(_role.equip(_role.data.skills[2], 0) and _role.equip(_role.skill_in(0), 1) and _role.skill_in(1) == _role.data.skills[2], "later it can be put on either key")


func _test_screens() -> void:
	await _become("old_man")
	var screen := get_parent().get_node("SkillScreen") as SkillScreen
	await _tap("skills")
	_check(screen.is_open() and _player.menu_open and not _player.has_control(), "K opens the skill screen")
	get_parent().get_node("InventoryScreen").open()
	_check(not get_parent().get_node("InventoryScreen").is_open(), "the backpack can't open on top of it")
	var cards := screen.find_children("*", "PerkCard", true, false).filter(func(c: PerkCard) -> bool: return not c.fixed)
	(cards[1] as PerkCard).pressed.emit()
	var want := 14 + PlayerRole.BASICS.perks.size() + PlayerRole.LEGENDS.perks.size() + 4 + PlayerRole.LEGENDS.skills.size()
	_check(_role.owned == [_role.data.perks[1].id], "clicking a card picks the perk (%d cards, %d perks and skills)" % [cards.size(), want])
	await _tap("skills")
	_check(not screen.is_open() and _player.has_control(), "K closes it")
	var select := get_parent().get_node("CharacterSelect")
	select.open(_player)
	_check(get_tree().paused and not GameState.running and select.find_children("*", "CharacterCard", true, false).size() == 8, "the choice shows 8 characters and holds the game")
	select._cards[2].grab_focus()
	select.start()
	await _wait(0.1)
	_check(_role.data.id == &"bd" and not get_tree().paused and GameState.running, "choosing somebody starts the run")


func _test_legends() -> void:
	await _become("affy")
	var legend := PlayerRole.LEGENDS.perks[0]
	_check(not _role.take_perk(legend) and _role.perk_problem(legend) != "" and not _role.equip(PlayerRole.LEGENDS.skills[0], 0), "a legend can't be bought (%s)" % _role.perk_problem(legend))
	var story := StoryLine.new()                # there is no town here
	story.automatic = false
	get_parent().add_child(story)
	story.step = ChapterData.ORDER.find(&"pharmacy") + 1
	await _wait(0.7)
	_check(_role.legends.has(&"nurses_hands") and _role.legends.has(&"her_bandage") and not _role.legends.has(&"foremans_grip"), "the campaign hands them out %s" % [_role.legends])
	_player.health.health = 20.0
	_player.wounds.infect(50.0)
	_player.wounds.bleed()
	_check(_use("nurses_hands") and _player.health.health == 80.0 and _player.wounds.infection < 16.0 and not _player.wounds.bleeding, "what they learned heals, stop the bleeding and hold back the fever")
	var state := _player.save_state()
	story.step = 0
	await _become("affy")
	_check(_role.legends.is_empty(), "a new run starts without")
	_player.load_state(state)
	_check(_role.legends.has(&"nurses_hands") and _role.skill_in(0).id == &"nurses_hands", "a saved run keeps them")
	story.step = ChapterData.ORDER.size()
	await _wait(0.7)
	var list := _crowd(3, 14.0)
	_player.camera_rig.pitch = -0.12
	_player.camera_rig.yaw = PI
	await _wait(0.2)
	_check(_use("walts_whistle"), "Moist's Whistle")
	await _wait(1.5)
	_check(list.all(func(z: Zombie) -> bool: return z.state_id == &"investigate" and z.last_known.z > _spot.z), "sends them where he points %s" % [_states(list)])
	story.free()


func _test_lessons() -> void:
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
	_check(BoonData.all().size() >= 20 and problems.is_empty(), "%d lessons with complete data %s" % [BoonData.all().size(), problems])
	_check(RunBoons.due(0) == 0 and RunBoons.due(ChapterData.ORDER.size()) == RunBoons.AFTER.size(), "%d steps of the campaign teach something" % RunBoons.AFTER.size())
	var boons := _player.boons
	var screen := get_parent().get_node("BoonScreen") as BoonScreen
	screen.automatic = false
	boons.learn(1)
	boons.learn(1)
	_check(boons.hand.size() == 3 and boons.pending == [1], "one step offers three, once")
	await _wait(3.0)
	_check(screen.is_open() and get_tree().paused and screen.find_children("*", "BoonCard", true, false).size() == 3, "the choice opens and the game waits")
	var first := boons.hand.duplicate()
	_check(boons.reroll() and boons.hand != first and not boons.reroll(), "one swap each time")
	boons.hand[1] = BoonData.find(&"weight")
	screen.pick(1)
	_check(not screen.is_open() and not get_tree().paused and is_equal_approx(_role.mult(&"melee_damage"), 1.15), "the pick works at once")
	boons.add(BoonData.find(&"weight"))
	var state := _player.save_state()
	boons.load_state({})
	_check(_role.mult(&"melee_damage") == 1.0, "a new run starts without")
	_player.load_state(state)
	_check(is_equal_approx(_role.mult(&"melee_damage"), 1.3), "a saved run keeps them")
	boons.load_state({"owned": {&"not_today": 1}})
	_player.health.reset()
	_hurt(900.0)
	_check(_player.health.health == 30.0 and boons.owned.is_empty(), "Not Today saves a life and is used up")
	boons.add(BoonData.find(&"six_rounds"))
	_check(_player.inventory.count(&"pistol_ammo") == 6, "gifts go into the backpack")
	screen.automatic = true


# ---------------------------------------------------------------- one at a time

func _test_affy() -> void:
	await _become("affy")
	_check(is_equal_approx(_role.mult(&"scrap_speed"), 1.4) and is_equal_approx(_role.mult(&"wear"), 0.75), "Affy takes things apart faster, and his weapons last longer")
	var hunters := _crowd(2, 9.0, 2.0, true)
	_player.camera_rig.yaw = PI
	await _wait(0.3)
	_check(_use("noisemaker"), "Noisemaker")
	await _wait(2.6)
	_check(hunters.all(func(z: Zombie) -> bool: return z.state_id == &"investigate" and z.last_known.distance_to(_spot) > 5.0), "draws hunters away %s" % [_states(hunters)])
	_manager.despawn_all()
	await _become("affy")
	_player.camera_rig.pitch = -0.2
	_use("gas_can")
	await _wait(1.6)
	var fires := _player.get_parent().get_children().filter(func(n: Node) -> bool: return n is FirePool)
	_check(fires.size() == 1, "the can bursts into flames")
	if fires:
		var z := _manager.spawn(WALKER, (fires[0] as Node3D).global_position)
		await _wait(2.0)
		_check(z.health.health < z.health.max_health, "and burns them (%.0f of %.0f left)" % [z.health.health, z.health.max_health])
	await _become("affy")
	_check(not _use("duct_tape"), "Duct Tape isn't wasted on empty hands")
	await _hold(&"spear")
	_player.inventory.slots[0].rounds = 1
	_check(_use("duct_tape") and _player.inventory.slots[0].rounds > 3, "Duct Tape mends what he holds (%d blows left)" % _player.inventory.slots[0].rounds)
	_check(_use("work_boots") and _role.mult(&"sprint_cost") == 0.0, "Work Boots: running costs nothing")


func _test_moist() -> void:
	await _become("moist")
	_check(is_equal_approx(_role.mult(&"spread"), 0.75) and _role.bonus(&"free_shots") > 0.0, "Big Moist aims better and saves rounds")
	await _hold(&"pistol")
	var w := _player.weapons
	var spread := w.get_spread_degrees()
	_check(_use("line_up") and w.get_spread_degrees() < spread * 0.4, "Line It Up: no more shaking")
	await _wait(8.3)
	_check(is_equal_approx(_role.mult(&"spread"), 0.75), "for 8 seconds")
	_check(not _role.use(0), "a skill on cooldown can't be used")
	var hunters := _crowd(2, 9.0, 2.0, true)
	_player.camera_rig.yaw = PI
	await _wait(0.3)
	_check(_use("controller"), "Controller Toss")
	await _wait(2.0)
	_check(hunters.all(func(z: Zombie) -> bool: return z.state_id == &"investigate"), "and they go and see %s" % [_states(hunters)])
	await _become("moist")
	hunters = _crowd(2, 9.0, 2.0, true)
	await _wait(0.4)
	_check(_use("afk") and _role.hidden, "I Am AFK")
	await _wait(5.0)
	_check(hunters.all(func(z: Zombie) -> bool: return z.is_unaware()) and _role.hidden, "they lose him %s" % [_states(hunters)])
	Input.action_press("move_back")
	await _wait(0.4)
	Input.action_release("move_back")
	_check(not _role.hidden, "until he moves")
	_check(_use("rage_quit") and is_equal_approx(_role.mult(&"melee_damage"), 1.6) and is_equal_approx(_player.health.damage_scale, 0.65), "Game's Over: hits harder, feels less")


func _test_old_man() -> void:
	await _become("old_man")
	var recipe: RecipeData = Items.recipes[0]
	_check(is_equal_approx(_player.crafter.time_for(recipe), recipe.craft_time / 1.4), "This Old Man crafts 40% faster")
	var root := get_tree().get_first_node_in_group("structure_root")
	var wall := Structure.spawn(root, Items.get_item(&"wood_wall").structure, Transform3D(Basis.IDENTITY, _spot + Vector3(0, 0, -4)))
	wall.strengthen(_role)
	_check(is_equal_approx(wall.health.max_health, wall.data.max_health * 1.4) and wall._repair_cost == maxi(1, roundi(wall.data.repair_amount * 0.5)), "buildings are tougher and cheaper to repair")
	wall.health.take_damage(DamageInfo.create(wall.health.max_health * 0.7, DamageInfo.Type.ZOMBIE, wall.global_position, Vector3.BACK, null))
	_check(_use("shore_up") and is_equal_approx(wall.health_ratio(), 0.7), "Shore It Up repairs nearby buildings")
	wall.take_away()
	await _wait(0.1)
	_check(not _use("shore_up"), "and isn't wasted when nothing is built")
	_player.camera_rig.pitch = -0.4
	_check(_use("snares"), "Foot Snares")
	await _wait(1.6)
	var traps := _gadgets()
	_check(traps.size() == 2, "two of them lie there (%d)" % traps.size())
	if traps:
		var z := _manager.spawn(WALKER, traps[0].global_position + Vector3(0.3, 0, 0))
		await _wait(0.5)
		_check(z.is_frozen() and _gadgets().size() == 1, "and hold whoever steps in")
	for trap in _gadgets():
		trap.queue_free()
	await _become("old_man")
	var hunters := _crowd(2, 8.0, 2.0, true)
	await _wait(0.4)
	_player.wounds.infect(30.0)
	_player.wounds.bleed()
	_check(_use("wife") and _role.hidden and _player.wounds.infection < 19.0 and not _player.wounds.bleeding, "Have You Met My Wife?: hidden, and she looks after him")
	await _wait(7.5)
	_check(not _role.hidden, "for a while")
	_check(_use("one_more_shift") and is_equal_approx(_player.health.damage_scale, 0.55) and hunters.size() == 2, "One More Shift: feels it less")


func _test_bunny() -> void:
	await _become("bunny")
	_check(_player.health.max_health == 140.0 and is_equal_approx(_role.mult(&"grab_strength"), 1.7), "Big Bunny Bar has 140 health and strong arms")
	var hunters: Array[Zombie] = [_spawn(Vector3(1, 0, -14), true), _spawn(Vector3(-1, 0, -15), true)]
	_player.camera_rig.yaw = PI
	_check(_use("bait_bunny"), "Bait Bunny hops out")
	await _wait(2.6)
	_check(hunters.all(func(z: Zombie) -> bool: return z.state_id == &"investigate"), "and the hunters want it more than her %s" % [_states(hunters)])
	await _become("bunny")
	var list := _crowd(4, 12.0)
	_check(_use("flock"), "Flock Cameras")
	await _wait(0.3)
	var sights := _player.get_parent().get_children().filter(func(n: Node) -> bool: return n is Reveal)
	_check(sights.size() == 1 and is_equal_approx(sights[0].reach, 45.0), "show them through the walls")
	_player.health.health = 50.0
	_player.wounds.bleed()
	_check(_use("on_the_house") and _player.health.health == 85.0 and not _player.wounds.bleeding, "On the House")
	list = _crowd(3, 5.0)
	_check(_use("last_call") and list.all(func(z: Zombie) -> bool: return z.is_frozen()), "Last Call freezes them")
	_grant([&"house_always"])
	_hurt(9000.0)
	_check(_player.health.health == 30.0 and not _player.health.is_dead(), "Last One Standing refuses one death")
	_check(_role._refuse_death() == 0.0, "but only once a day")
	Events.day_started.emit(2)
	_check(_role._refuse_death() == 30.0, "and works again after dawn")


func _test_tdog() -> void:
	await _become("tdog")
	_check(is_equal_approx(_role.mult(&"nourish"), 1.4) and is_equal_approx(_role.mult(&"hunger"), 0.7), "TDOG makes food last")
	_player.needs.food = 20.0
	_player.health.health = 50.0
	_check(_use("order_up") and _player.health.health == 75.0 and _player.needs.food > 50.0, "Beans, Greens, Potato, Tomato: a meal out of nothing")
	_player.wounds.infect(60.0)
	_player.wounds.bleed()
	_check(_use("cauterize") and absf(_player.health.health - 60.0) < 0.5 and _player.wounds.infection < 31.0 and not _player.wounds.bleeding, "Cauterize burns the infection out, and hurts")
	_player.camera_rig.pitch = 0.0
	var hunters := _crowd(3, 16.0, 2.0)
	_check(_use("smoke_out"), "Smoke Them Out")
	await _wait(2.0)
	_check(hunters.all(func(z: Zombie) -> bool: return z.state_id == &"investigate"), "they come for the smell %s" % [_states(hunters)])
	for n in _player.get_parent().get_children():
		if n is Smoker:
			n.free()
	await _hold(&"machete")
	var worn := _player.inventory.slots[0].rounds
	var z := _crowd(1, 1.3)[0]
	_check(_use("carve") and is_equal_approx(_role.mult(&"melee_damage"), 1.65), "Carving Hand: hits harder")
	await _tap("fire")
	await _wait(1.0)
	_check(z.health.health < z.health.max_health and _player.inventory.slots[0].rounds == worn, "and nothing wears out")


func _test_rick() -> void:
	await _become("affy")
	var plain := await _creep()
	await _become("rick")
	var his := await _creep()
	_check(absf(his / plain - 1.6) < 0.05, "Rick is 60%% faster crouched (%.2f m/s, others %.2f)" % [his, plain])
	_player.crouch_amount = 1.0
	_check(absf(_player.step_noise(&"wood", his) - _player.step_noise(&"wood", plain)) < 0.05, "and no louder for it")
	_player.crouch_amount = 0.0
	var box := _container("crate", Vector3(0, 0, -1.4))
	var heard: Array[float] = []
	var listen := func(_at: Vector3, radius: float, source: Node) -> void:
		if source == _player:
			heard.append(radius)
	Events.noise_emitted.connect(listen)
	box.make_noise(_player)
	_check(heard.is_empty(), "nothing he opens makes a sound")
	_role.data = CharacterData.find(&"affy")
	_role.refresh()
	box.make_noise(_player)
	_check(heard == [6.0], "others are heard doing it %s" % [heard])
	heard.clear()
	await _become("rick")
	var things := _haul("crate", 4000)
	var count := _pieces
	_grant([&"only_the_best", &"deep_pockets"])
	_haul("crate", 4000)
	var perked := _pieces
	await _become("affy")
	var others := _haul("crate", 4000)
	_check(things > others * 1.3 and things < others * 2.0, "he finds more: %.2f things in a crate, others %.2f" % [things, others])
	_check(perked > count and perked < _pieces * 2.6, "with the perks for it: %.2f pieces a crate, without %.2f, others %.2f" % [perked, count, _pieces])
	var table: LootTable = load("res://resources/loot/medical.tres")
	var rare := [0, 0]
	for i in 6000:
		for lucky in 2:
			rare[lucky] += table.roll(lucky * 0.5).filter(func(s: ItemStack) -> bool: return s.item.id == &"medkit" or s.item.id == &"antibiotics").size()
	_check(rare[1] > rare[0] * 1.2, "and rare things more often (%d medkits and doses, others %d)" % [rare[1], rare[0]])

	await _become("rick")
	_check(_use("case_joint"), "Cases the Joint")
	var marks := LootSight.marks(get_tree(), _player.global_position, 6.0)
	_check(marks.any(func(m: Array) -> bool: return m[2]), "shows the crate")
	box.fill(_player)
	marks = LootSight.marks(get_tree(), _player.global_position, 6.0)
	_check(not marks.any(func(m: Array) -> bool: return m[2]), "but not once it has been searched")
	_check(_player.get_parent().get_children().any(func(n: Node) -> bool: return n is LootSight), "for a while")

	await _become("rick")
	box.global_position = _spot + Vector3(-1.4, 0, 0)        # out of the way
	await _walk_a_bit()
	_check(not heard.is_empty(), "his steps are heard like anybody's %s" % [heard.slice(0, 2)])
	_player.global_position = _spot
	_check(_use("soft_shoe") and _role.mult(&"step_noise") == 0.0, "Soft Shoe")
	heard.clear()
	await _walk_a_bit()
	_check(heard.is_empty(), "no step of his is heard %s" % [heard])
	Input.action_press("sprint")
	await _walk_a_bit()
	Input.action_release("sprint")
	_check(not heard.is_empty(), "until he runs")
	Events.noise_emitted.disconnect(listen)

	await _become("rick")
	box.inventory.clear()
	_check(_use("second_look") and not box.inventory.is_empty() and box.picked_over, "Second Look finds something in an empty crate")
	get_parent().get_node("InventoryScreen").close()
	_check(not _use("second_look") and _role.cooldown_left(0) <= 0.0, "once, and it isn't wasted on the same one")
	var state := box.save_state(get_parent())
	box.picked_over = false
	box.load_state(state)
	_check(box.picked_over, "a saved game remembers")

	await _become("rick")
	box.searched = false
	_grant([&"glint"])
	_check(_role.bonus(&"loot_sight") == 20.0, "An Eye for It")
	box.global_position = _spot + Vector3(0.6, 0, -9.0)
	await _wait(0.6)
	var eye := _player.get_node("KeenEye") as KeenEye
	_check(eye.seen.any(func(at: Vector3) -> bool: return at.distance_to(box.global_position) < 1.0), "notices a crate 9 metres away")
	box.global_position = _spot + Vector3(0.6, 0, -24.0)
	await _wait(0.6)
	_check(not eye.seen.any(func(at: Vector3) -> bool: return at.distance_to(box.global_position) < 1.0), "but not at 24")
	box.free()

	await _become("rick")
	_check(_use("slide") and _role.hidden, "Smooth Exit: out of sight")
	await _wait(0.9)
	_check(_player.global_position.distance_to(_spot) > 8.5, "and out of there (%.1f m)" % _player.global_position.distance_to(_spot))
	await _wait(6.4)
	_check(_role.hidden, "still")
	await _wait(1.4)
	_check(not _role.hidden, "for 8 seconds")


func _walk_a_bit() -> void:
	Input.action_press("move_forward")
	await _wait(1.0)
	Input.action_release("move_forward")


## How fast the player gets along crouched.
func _creep() -> float:
	_player.crouching = true
	Input.action_press("move_forward")
	await _wait(1.0)
	var speed := _player.get_horizontal_speed()
	Input.action_release("move_forward")
	_player.crouching = false
	await _wait(0.4)
	return speed


func _container(kind: String, offset: Vector3) -> LootContainer:
	var box := LootContainer.new()
	box.data = load("res://resources/containers/%s.tres" % kind)
	_player.get_parent().add_child(box)
	box.global_position = _spot + offset
	return box


## Things in a container of that kind, on average (and in _pieces every nail of them), when the player is the one who opens it.
func _haul(kind: String, times: int) -> float:
	var box := _container(kind, Vector3(0, 0, -30.0))
	var things := 0
	var pieces := 0
	for i in times:
		box.searched = false
		box.inventory.clear()
		box.fill(_player)
		things += box.inventory.slots.filter(func(s: ItemStack) -> bool: return s != null).size()
		for s in box.inventory.slots:
			pieces += s.count if s else 0
	_pieces = pieces / float(times)
	box.free()
	return things / float(times)


func _test_bd() -> void:
	await _become("bd")
	_check(is_equal_approx(_role.mult(&"visibility"), 0.7) and is_equal_approx(_role.mult(&"noise"), 0.7), "BD is harder to see and hear")
	var z := _crowd(1, 6.0)[0]
	_check(is_equal_approx(_role.ambush_mult(z), 1.4), "and hits the unaware harder")
	var hunters := _crowd(3, 7.0, 1.4, true)
	await _wait(0.2)
	_check(_use("stare") and hunters.any(func(h: Zombie) -> bool: return h.is_frozen()), "Thousand-Yard Stare")
	await _become("bd")
	_check(_use("shadow_step") and _role.hidden, "Behind You hides him")
	await _wait(0.8)
	_check(_player.global_position.distance_to(_spot) > 5.0, "somewhere else (%.1f m)" % _player.global_position.distance_to(_spot))
	await _become("bd")
	hunters = _crowd(5, 5.0, 0.4)
	await _wait(0.2)
	_check(_use("knives"), "Three Knives")
	await _wait(0.4)
	_check(hunters.filter(func(h: Zombie) -> bool: return h.health.health < h.health.max_health).size() >= 3, "hit the row")
	await _become("bd")
	hunters = _crowd(2, 9.0, 2.0, true)
	await _wait(0.5)
	_check(_use("one_of_them") and _role.hidden, "One of Them")
	_player.global_position = _spot + Vector3(9, 0, 9)
	_player.reset_physics_interpolation()
	await _wait(4.0)
	_check(hunters.all(func(h: Zombie) -> bool: return h.is_unaware()), "they lose him %s" % [_states(hunters)])
	_role.on_attack()
	_check(not _role.hidden, "hitting one ends it")


func _test_lapper() -> void:
	await _become("lapper")
	_check(is_equal_approx(_role.mult(&"noise"), 0.85) and not _role.data.passives[0].shared.is_empty(), "Lapper makes his friends quieter, too")
	_check(_use("ping") and _player.get_parent().get_children().any(func(n: Node) -> bool: return n is Reveal), "Ping")
	var list := _crowd(3, 8.0, 1.5)
	await _wait(0.2)
	_check(_use("root_access"), "Root Access")
	await _wait(0.4)
	_check(list.filter(func(z: Zombie) -> bool: return z.is_hacked()).size() == 1, "takes over one of them")
	await _become("lapper")
	list = _crowd(1, 7.0)
	list[0].health.max_health = 5000.0
	list[0].health.reset()
	_check(_use("drone"), "Help Desk")
	await _wait(4.0)
	_check(list[0].health.health < 5000.0, "the drone shoots at them (%.0f damage)" % (5000.0 - list[0].health.health))
	await _become("lapper")
	await _wait(4.5)
	_hurt(40.0)
	_player.global_position = _spot + Vector3(4, 0, 0)
	_player.reset_physics_interpolation()
	await _wait(0.5)
	_check(_use("ctrl_z"), "Ctrl+Z")
	await _wait(1.2)
	_check(_player.health.health == 100.0 and _player.global_position.distance_to(_spot) < 1.0, "takes it back (%.0f health, %.1f m)" % [_player.health.health, _player.global_position.distance_to(_spot)])
