## Works through a queue of recipes. Materials are used up when each item is finished.
class_name Crafter
extends Node

const DONE_SOUND := preload("res://assets/audio/generated/craft_done.wav")
const MAX_QUEUE := 20

var queue: Array[RecipeData] = []
## What the player is saving up for: shown on the HUD, see track().
var goal: RecipeData
var _told := false                     # that everything for it is there
var _time := 0.0

@onready var _player := get_parent() as Player


func _ready() -> void:
	if not _player is Teammate:
		_player.inventory.changed.connect(_watch_goal)


## Keeps an eye on what a recipe still needs. The same one again: not any more.
func track(recipe: RecipeData) -> void:
	goal = null if recipe == goal else recipe
	_told = goal != null and goal.can_craft(_player.inventory)


func _watch_goal() -> void:
	if goal == null:
		return
	var ready_now := goal.can_craft(_player.inventory)
	if ready_now and not _told:
		Events.notice.emit("You have everything for the %s" % goal.result.display_name, Events.NOTICE_ITEM)
	_told = ready_now


func save_state() -> StringName:
	return goal.result.id if goal else &""


func load_state(id: StringName) -> void:
	var at := Items.recipes.find_custom(func(r: RecipeData) -> bool: return r.result.id == id)
	goal = null
	if at >= 0:
		track(Items.recipes[at])


## The best bench in reach, and whether there is a fire. See RecipeData.station.
func can_make_here(recipe: RecipeData) -> bool:
	if recipe.station == 0:
		return true
	for n: Node3D in get_tree().get_nodes_in_group(StationStructure.GROUP):
		var level: int = n.get_meta(&"station")
		if (level == recipe.station or (level == 3 and recipe.station == 2)) and n.global_position.distance_to(_player.global_position) < StationStructure.REACH:
			return true
	return false


## Adds up to `times` crafts, as far as the materials reach. Returns how many were added.
func enqueue(recipe: RecipeData, times := 1) -> int:
	if not recipe.is_known() or not can_make_here(recipe):
		return 0
	var added := mini(times, affordable(recipe))
	for i in added:
		queue.append(recipe)
	return added


func cancel_all() -> void:
	queue.clear()
	_time = 0.0


## 0..1 for the item being made, 0 when idle.
func progress() -> float:
	return clampf(_time / _craft_time(), 0.0, 1.0) if queue else 0.0


## The queue with equal things in a row put together: [{recipe, count, from}].
func batches() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in queue.size():
		if out.is_empty() or out[-1].recipe != queue[i]:
			out.append({"recipe": queue[i], "count": 0, "from": i})
		out[-1].count += 1
	return out


func cancel_batch(index: int) -> void:
	var batch := batches()[index]
	for i in batch.count:
		queue.remove_at(batch.from)
	if index == 0:
		_time = 0.0


func time_for(recipe: RecipeData) -> float:
	return recipe.craft_time / _player.role.mult(&"craft_speed")


func _physics_process(delta: float) -> void:
	if queue.is_empty():
		return
	if _player.health.is_dead():
		cancel_all()
		return
	if not can_make_here(queue[0]):
		Events.notice.emit("You walked away from the bench", Events.NOTICE_WARN)
		cancel_all()
		return
	_time += delta
	if _time < _craft_time():
		return
	_time = 0.0
	var recipe: RecipeData = queue.pop_front()
	if not recipe.can_craft(_player.inventory):
		Events.notice.emit("Not enough materials", Events.NOTICE_WARN)
		cancel_all()
		return
	if recipe == goal:
		goal = null
	if randf() < _player.role.bonus(&"free_craft"):
		Events.notice.emit("Made from offcuts: no materials used", Events.NOTICE_ITEM)
	else:
		for id: StringName in recipe.ingredients:
			_player.inventory.take(id, recipe.ingredients[id])
	var stack := ItemStack.create(recipe.result, recipe.amount)
	_player.pick_up(stack)
	if stack.count > 0:
		Net.loot.drop(stack, _player.global_position)
	AudioManager.play_2d(DONE_SOUND, -6.0, 0.05)
	Events.item_crafted.emit(recipe.result.id)


func _craft_time() -> float:
	return time_for(queue[0])


## How many more of these the materials reach for, after everything that is already on the list.
func affordable(recipe: RecipeData) -> int:
	if not recipe.is_known():
		return 0
	var most := MAX_QUEUE - queue.size()
	for id: StringName in recipe.ingredients:
		var left := _player.inventory.count(id)
		for q in queue:
			left -= q.ingredients.get(id, 0)
		most = mini(most, left / int(recipe.ingredients[id]))
	return maxi(most, 0)
