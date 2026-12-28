## Who the player is: passive abilities, perks bought with levels, and two active skills.
## Everything that changes a number is a modifier; other systems ask mult() or bonus() for it,
## so weapons, items and buildings never need to know which character is playing.
class_name PlayerRole
extends Node

signal changed
## By the player at this computer, so friends can be shown it.
signal skill_used(index: int, lasts: float)
signal skill_ended(index: int)

## What modifiers may change. Fractions are read with mult(), plain amounts with bonus().
## Skills add their own: "<skill id>_time", "_power", "_reach" and "_rest", all fractions, and "_count".
const STATS: Array[StringName] = [
	&"gun_damage", &"headshot", &"fire_rate", &"reload_speed", &"draw_speed", &"spread", &"recoil", &"aim_move",
	&"melee_damage", &"melee_speed", &"melee_stamina", &"ambush", &"last_stand", &"skill_rest", &"xp_gain",
	&"damage_taken", &"stamina_regen", &"sprint_cost", &"move_speed", &"nourish", &"hunger",
	&"noise", &"step_noise", &"open_noise", &"crouch_speed", &"visibility", &"interact_speed", &"craft_speed", &"repair_cost",
	&"structure_health", &"turret_damage", &"stacks", &"haul", &"trap_damage", &"trap_wear",
	&"bleed_chance", &"infection", &"grab_chance", &"grab_time", &"grab_strength", &"takedown_speed", &"wear", &"scrap_yield", &"scrap_speed",
	# plain amounts
	&"quiet_heal", &"quiet_stamina", &"max_health", &"max_stamina", &"carry", &"free_shots", &"refund_rounds", &"cleave", &"melee_reach", &"melee_leech",
	&"melee_kill_heal", &"cheat_death", &"free_craft", &"salvage", &"loot_chance", &"loot_luck", &"loot_sight", &"decoy_blast",
	&"pierce", &"thorns", &"regen", &"gun_kill_heal", &"kill_stamina", &"kill_cooldown", &"spare_life", &"crew_size", &"smoker_blast",
	# chances
	&"shove_damage", &"shove_reach",
	&"crit", &"dodge", &"burn_chance", &"chain", &"kill_blast", &"execute",
]
const LONGEST_REST := 300.0           ## seconds; no skill takes longer to come back
const SLOTS := 2                     ## skills that can be carried at once
const MAX_LEVEL := 20
const BONUS_EVERY := 4               ## every so many levels there are two perks at once
const BASICS: PerkBook = preload("res://resources/perks/basics.tres")
const LEGENDS: PerkBook = preload("res://resources/perks/legends.tres")
const NIGHT_XP := 80
const SEARCH_XP := 6
const CRAFT_XP := 8
const HEADSHOT_XP := 3
const LEAD_REACH := 20.0             ## metres around a friend who shares a passive
const SHARED_XP := 0.35              ## for a kill a friend made
const LEVEL_SOUND := preload("res://assets/audio/generated/level_up.wav")
const READY_SOUND := preload("res://assets/audio/generated/skill_ready.wav")
const DENIED_SOUND := preload("res://assets/audio/generated/dry_fire.wav")

var data: CharacterData:                 ## null = nobody in particular (automated tests)
	set(who):
		data = who
		skills.assign((who.skills if who else []) + LEGENDS.skills)
var skills: Array[SkillData] = []        ## the character's own, and those the story gives to everybody
var level := 1
var xp := 0                          ## towards the next level
var points := 0                      ## perks waiting to be picked
var owned: Array[StringName] = []
var legends: Array[StringName] = []  ## perks and skills earned in the story
var hidden := false                  ## zombies can't see the player at all (Vanish)

var focus: Zombie                    ## what the player hit last
var focus_at := -100000              ## and when
var habit: RoleHabit                 ## a passive that does something by itself, or null

var _sums := {}
var equipped: Array[int] = [0, 1]    ## which of the skills are on the two keys

var _cooldown: Array[float] = []     # per skill
var _since: Array[float] = []        # seconds since it was used
var _active: Array[float] = []
var _effects: Array[SkillEffect] = []
var _base_health := 0.0
var _healthy := 0.0                   ## the most health without the infection
var _base_stamina := 0.0
var _night := false
var _shown := {}                     # skill index -> SkillEffect of a friend that lasts
var _auras := {}                     # skill index -> SkillAura of a friend
var _cheated := 0                    # deaths refused since the last dawn
var _leads := {}                     # friends nearby who share something -> what
var _leads_in := 0.0
var _legends_in := 0.0               # seconds until the story is asked again

@onready var _player := get_parent() as Player


func _ready() -> void:
	if _player is Teammate:
		return
	(func() -> void: _player.boons.changed.connect(_recompute)).call_deferred()
	Events.zombie_killed.connect(func(z: ZombieData, headshot: bool, _pos: Vector3) -> void:
		add_xp(roundi(z.xp * SHARED_XP) if Net.others_kill else z.xp + (HEADSHOT_XP if headshot else 0)))
	Events.container_searched.connect(add_xp.bind(SEARCH_XP))
	Events.item_crafted.connect(func(_id: StringName) -> void: add_xp(CRAFT_XP))
	Events.day_started.connect(func(_day: int) -> void:
		_cheated = 0
		add_xp(NIGHT_XP))


## Starts the run as this character: gear, clothes and passives.
func choose(p_data: CharacterData) -> void:
	if data == null:
		_base_health = _player.health.max_health
		_base_stamina = _player.stats.max_stamina
	data = p_data
	_effects.clear()
	if habit:
		habit.stop(_player)
	habit = null
	equipped = [0, 1]
	if level == 1 and owned.is_empty():
		points = 1
	_cooldown.resize(skills.size())
	_cooldown.fill(0.0)
	_since.resize(skills.size())
	_since.fill(100.0)
	_active.resize(skills.size())
	_active.fill(0.0)
	for skill in skills:
		_effects.append(skill.effect.new() if skill.effect else SkillEffect.new())
	for passive in data.passives:
		if passive.habit:
			habit = passive.habit.new()
			habit.start(_player)
	_player.health.refuse_death = _refuse_death
	_player.health.filter = func(info: DamageInfo) -> float: return CombatProcs.defend(_player, info)
	_recompute()
	_player.health.reset()
	_player.stats.restore(1000.0)
	_player.model.dress(data.looks)
	_player.weapons.unequip()
	_player.inventory.clear()
	for id: StringName in _player.starting_kit:           # the same nothing for everybody
		_player.inventory.add(Items.stack(id, _player.starting_kit[id]))
	_player.weapons.equip(0)


# ---------------------------------------------------------------- numbers

## Factor for a fractional stat: 1.0 = unchanged.
func mult(stat: StringName) -> float:
	return maxf(1.0 + _sums.get(stat, 0.0), 0.0)


## Total of a plain stat: 0 = nothing.
func bonus(stat: StringName) -> float:
	return _sums.get(stat, 0.0)


func power(skill: SkillData) -> float:
	return skill.power * mult(StringName(skill.id + "_power"))


func reach(skill: SkillData) -> float:
	return skill.reach * mult(StringName(skill.id + "_reach"))


## How many more of whatever it throws or hits.
func extra(skill: SkillData) -> int:
	return int(bonus(StringName(skill.id + "_count")))


func duration(skill: SkillData) -> float:
	return skill.duration * mult(StringName(skill.id + "_time"))


func rest(skill: SkillData) -> float:
	return clampf(skill.cooldown * mult(StringName(skill.id + "_rest")) * mult(&"skill_rest"), soonest(skill), LONGEST_REST)


## The shortest pause between two uses. What makes its owner stronger for a while can't last forever.
func soonest(skill: SkillData) -> float:
	return minf(maxf(skill.fastest, duration(skill) + 3.0 if not skill.modifiers.is_empty() else 0.0), LONGEST_REST)


func _recompute() -> void:
	_sums.clear()
	if data == null:
		return
	for perk in data.passives:
		_add(perk)
	for perk: PerkData in data.perks + BASICS.perks + LEGENDS.perks:
		if owned.has(perk.id) or legends.has(perk.id):
			_add(perk)
	for what: Dictionary in _leads.values():      # the friend may have left the game by now
		_add_all(what)
	for boon in _player.boons.list():
		for n in int(_player.boons.owned[boon.id]):
			_add(boon)
	for i in _active.size():
		if _active[i] > 0.0:
			_add_all(skills[i].modifiers)
	_add_all(_player.wounds.modifiers())
	if habit and habit.active():
		_add_all(habit.modifiers)
	if _player.weapons.current:
		_add_all(_player.weapons.current.modifiers)
	if _base_health <= 0.0:              # a friend's body was never asked to choose
		_base_health = _player.health.max_health
		_base_stamina = _player.stats.max_stamina
	_player.stats.max_stamina = _base_stamina + bonus(&"max_stamina")
	_player.inventory.max_weight = _player.carry_weight + bonus(&"carry")
	_player.inventory.stack_factor = mult(&"stacks")
	_player.health.damage_scale = mult(&"damage_taken")
	var max_health := _base_health + bonus(&"max_health")
	var healthy := max_health - _ill(&"max_health")
	var gained := healthy - (_healthy if _healthy > 0.0 else _base_health)
	_healthy = healthy
	if max_health != _player.health.max_health:
		_player.health.max_health = max_health
		_player.health.health = minf(_player.health.health, max_health)
		_player.health.health_changed.emit(_player.health.health, max_health)
	if gained > 0.0:                     # a perk brings its health along, getting over a fever doesn't
		_player.health.heal(gained)
	changed.emit()


func _ill(stat: StringName) -> float:
	return _player.wounds.modifiers().get(stat, 0.0)


## Counts everything together again, after something changed.
func refresh() -> void:
	_recompute()


func _add(perk: PerkData) -> void:
	if perk.when == PerkData.When.ALWAYS or _night:
		_add_all(perk.modifiers)


func _add_all(modifiers: Dictionary) -> void:
	for stat: StringName in modifiers:
		_sums[stat] = _sums.get(stat, 0.0) + modifiers[stat]


# ---------------------------------------------------------------- levels and perks

func xp_needed() -> int:
	return 130 + 42 * (level - 1)


## How many perks somebody of that level has had to pick altogether.
static func points_by(lvl: int) -> int:
	return lvl + floori(lvl / float(BONUS_EVERY))


func add_xp(amount: int) -> void:
	if data == null or level >= MAX_LEVEL or _player.health.is_dead():
		return
	xp += roundi(amount * mult(&"xp_gain") * _player.unseen.factor())
	while level < MAX_LEVEL and xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		var gained := points_by(level) - points_by(level - 1)
		points += gained
		AudioManager.play_2d(LEVEL_SOUND, -16.0)
		Events.notice.emit("You are getting better at this  ·  %s" % Controls.key_name(&"skills"), HudDraw.BONE)
		for skill in skills:
			if skill.level == level and skill.deed == &"":
				Events.notice.emit("New skill: %s" % skill.display_name, data.color)
	if level >= MAX_LEVEL:
		xp = 0
	changed.emit()


## Why a perk can't be taken right now; empty = it can.
func perk_problem(perk: PerkData) -> String:
	if perk.deed != &"":
		return "Earned" if legends.has(perk.id) else Deed.text(perk.deed)
	if owned.has(perk.id):
		return "Owned"
	if owned.size() < perk.needs:
		return "Needs %d perk%s" % [perk.needs, "" if perk.needs == 1 else "s"]
	return "" if points > 0 else "Next level"


func take_perk(perk: PerkData) -> bool:
	if perk_problem(perk) != "":
		return false
	points -= 1
	owned.append(perk.id)
	AudioManager.play_2d(LEVEL_SOUND, -8.0, 0.0)
	_recompute()
	return true


## Asks the story what has been done, and takes what belongs to it.
func _collect_legends() -> void:
	var before := legends.size()
	for legend: Resource in (LEGENDS.perks as Array) + (LEGENDS.skills as Array):
		if not legends.has(legend.id) and Deed.done(legend.deed, get_tree()):
			legends.append(legend.id)
			Events.notice.emit(legend.display_name, HudDraw.GOLD)
	if legends.size() > before:
		AudioManager.play_2d(LEVEL_SOUND, -2.0, 0.0)
		_recompute()


# ---------------------------------------------------------------- active skills

func _unhandled_input(event: InputEvent) -> void:
	if data == null or not _player.has_control():
		return
	for slot in SLOTS:
		if event.is_action_pressed("skill_%d" % (slot + 1)):
			use(slot)


func skill_in(slot: int) -> SkillData:
	return skills[equipped[slot]]


func is_unlocked(skill: SkillData) -> bool:
	return level >= skill.level if skill.deed == &"" else legends.has(skill.id)


## Puts a skill on a key. If it was on the other key, the two trade places.
func equip(skill: SkillData, slot: int) -> bool:
	var index := skills.find(skill)
	if index < 0 or not is_unlocked(skill) or equipped[slot] == index:
		return false
	var other := equipped.find(index)
	if other >= 0:
		equipped[other] = equipped[slot]
	elif _active[equipped[slot]] > 0.0:
		_end(equipped[slot])
	equipped[slot] = index
	AudioManager.play_2d(READY_SOUND, -10.0)
	changed.emit()
	return true


func use(slot: int) -> bool:
	var index := equipped[slot]
	var skill := skills[index]
	if _cooldown[index] > 0.0 or not _effects[index].start(_player, skill):
		AudioManager.play_2d(DENIED_SOUND, -10.0)
		return false
	_cooldown[index] = rest(skill)
	_since[index] = 0.0
	_active[index] = duration(skill)
	if skill.shout:
		_say_line()
	if skill.noise > 0.0:
		Events.noise_emitted.emit(_player.global_position, skill.noise * mult(&"noise"), _player)
	skill_used.emit(index, _active[index])
	if _active[index] > 0.0:
		_recompute()
	return true


## Out loud, in their own voice. BD says nothing.
func _say_line() -> void:
	var voice := data.looks.voice
	if voice:
		AudioManager.play_2d(voice, 1.0, 0.0)
		Events.spoken.emit(data.display_name, data.looks.line, voice.get_length() + 0.4)


## Seconds until a skill can be used again.
func cooldown_left(slot: int) -> float:
	return _cooldown[equipped[slot]]


func hurry_skills(seconds: float) -> void:
	for i in _cooldown.size():
		_cooldown[i] = minf(_cooldown[i], maxf(_cooldown[i] - seconds, soonest(skills[i]) - _since[i]))


## 1 at the start of a lasting skill, down to 0 when it ends.
func active_ratio(slot: int) -> float:
	var index := equipped[slot]
	return clampf(_active[index] / maxf(duration(skills[index]), 0.01), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if data == null:
		return
	for i in skills.size():
		_since[i] += delta
		_effects[i].watch(_player, delta)
		if _cooldown[i] > 0.0:
			_cooldown[i] -= delta
			if _cooldown[i] <= 0.0 and equipped.has(i):
				AudioManager.play_2d(READY_SOUND, -12.0)
		if _active[i] > 0.0:
			_active[i] -= delta
			_effects[i].tick(_player, skills[i], delta)
			if _active[i] <= 0.0 or _player.health.is_dead():
				_end(i)
	if habit:
		habit.tick(_player, delta)
	_leads_in -= delta
	if _leads_in <= 0.0 and Net.active:
		_leads_in = 0.5
		_look_for_leads()
	_legends_in -= delta
	if _legends_in <= 0.0 and GameState.running and not _player is Teammate:
		_legends_in = 0.5
		_collect_legends()
	if bonus(&"regen") > 0.0 and not _player.health.is_dead():
		_player.health.heal(bonus(&"regen") * delta)
	var clock := get_tree().get_first_node_in_group("day_night") as DayNight
	if clock and clock.is_night != _night:
		_night = clock.is_night
		_recompute()


## Friends who make those around them better, see PerkData.shared.
func _look_for_leads() -> void:
	var now := {}
	for t: Teammate in get_tree().get_nodes_in_group("teammate"):
		if t.role.data == null or t.downed or t.global_position.distance_to(_player.global_position) > LEAD_REACH:
			continue
		for p in t.role.data.passives:
			if not p.shared.is_empty():
				now[t] = p.shared
	if now.keys() != _leads.keys():
		_leads = now
		_recompute()


## Something ended it before its time.
func cut_short(skill: SkillData) -> void:
	var index := skills.find(skill)
	if index >= 0 and _active[index] > 0.0:
		_end(index)


func _end(index: int) -> void:
	_active[index] = 0.0
	_effects[index].stop(_player)
	skill_ended.emit(index)
	_recompute()


# ---------------------------------------------------------------- a friend's skills, for show

## Runs the effect from a friend's body. Net.ghost is on, so it changes nothing.
func show_skill(index: int, lasts: float) -> void:
	var skill := skills[index]
	var effect: SkillEffect = skill.effect.new() if skill.effect else SkillEffect.new()
	effect.start(_player, skill)
	if skill.shout and data.looks.voice:
		(_player as Teammate).speak(data.looks.line, data.looks.voice)
	var mate := _player as Teammate
	mate.call_out(skill, lasts)
	if lasts > 0.0:
		if _auras.has(index) and is_instance_valid(_auras[index]):
			_auras[index].queue_free()
		_auras[index] = SkillAura.on(mate, lasts)
		_shown[index] = effect


func show_skill_over(index: int) -> void:
	if _shown.has(index):
		_shown[index].stop(_player)
		_shown.erase(index)
	if _auras.has(index) and is_instance_valid(_auras[index]):
		_auras[index].queue_free()
	_auras.erase(index)


# ---------------------------------------------------------------- what happens in a fight

## The weapon was used. Ends skills that don't survive it.
func on_attack() -> void:
	if data == null or _player is Teammate:
		return
	for i in skills.size():
		if _active[i] > 0.0 and skills[i].ends_on_attack:
			_end(i)


## Extra damage on zombies that have no idea the player is there.
func ambush_mult(target: Node) -> float:
	var z := target as Zombie
	return mult(&"ambush") if z and z.is_unaware() else 1.0


## The player's own weapon hurt something.
func on_hit(type: DamageInfo.Type, headshot: bool, killed: bool, target: Zombie = null, at := Vector3.ZERO) -> void:
	if _player is Teammate:
		return
	if target:
		focus = target
		focus_at = Time.get_ticks_msec()
		CombatProcs.on_hit(_player, target, type, killed, at)
	if type == DamageInfo.Type.MELEE:
		_player.health.heal(bonus(&"melee_leech") + (bonus(&"melee_kill_heal") if killed else 0.0))
	elif headshot and killed:
		_player.weapons.refund(int(bonus(&"refund_rounds")))


## Called when a blow would kill. Returns the health to go on with, 0 = die.
func _refuse_death() -> float:
	if int(bonus(&"cheat_death")) > _cheated:
		_cheated += 1
	elif bonus(&"spare_life") > 0.0:
		_player.boons.spend(&"not_today")
	else:
		return 0.0
	Events.notice.emit("Too stubborn to die", data.color)
	AudioManager.play_2d(LEVEL_SOUND, -2.0)
	return 30.0


# ---------------------------------------------------------------- saving

func save_state() -> Dictionary:
	return {"id": data.id, "level": level, "xp": xp, "points": points, "owned": owned.duplicate(), "legends": legends.duplicate(),
			"cooldown": _cooldown.duplicate(), "equipped": equipped.duplicate(), "cheated": _cheated}


func load_state(s: Dictionary) -> void:
	var who := CharacterData.find(s.id)
	if who:
		choose(who)
	level = s.level
	xp = s.xp
	# Perks that no longer exist can be picked again.
	owned.assign(s.owned.filter(func(id: StringName) -> bool: return (data.perks + BASICS.perks).any(func(p: PerkData) -> bool: return p.id == id)))
	points = maxi(points_by(level) - owned.size(), 0)      # also for saves from when there were fewer
	legends.assign(s.get("legends", []))
	for i in mini(s.cooldown.size(), _cooldown.size()):
		_cooldown[i] = minf(s.cooldown[i], LONGEST_REST)
	equipped.assign(s.get("equipped", [0, 1]))
	_cheated = int(s.cheated)
	_recompute()
