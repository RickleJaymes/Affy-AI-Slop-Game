## Works through a queue of recipes. Materials are used up when each item is finished.
class_name Crafter
extends Node

const DONE_SOUND := preload("res://assets/audio/generated/craft_done.wav")
const MAX_QUEUE := 20

var queue: Array[RecipeData] = []
var _time := 0.0

@onready var _player := get_parent() as Player


## Adds up to `times` crafts, as far as the materials reach. Returns how many were added.
func enqueue(recipe: RecipeData, times := 1) -> int:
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
	_time += delta
	if _time < _craft_time():
		return
	_time = 0.0
	var recipe: RecipeData = queue.pop_front()
	if not recipe.can_craft(_player.inventory):
		Events.notice.emit("Not enough materials", Events.NOTICE_WARN)
		cancel_all()
		return
	if randf() < _player.role.bonus(&"free_craft"):
		Events.notice.emit("Made from offcuts: no materials used", Events.NOTICE_ITEM)
	else:
		for id: StringName in recipe.ingredients:
			_player.inventory.take(id, recipe.ingredients[id])
	var stack := ItemStack.create(recipe.result, recipe.amount)
	_player.pick_up(stack)
	if stack.count > 0:
		Pickup.spawn(_player.get_parent() as Node3D, stack, _player.global_position)
	AudioManager.play_2d(DONE_SOUND, -6.0, 0.05)


func _craft_time() -> float:
	return time_for(queue[0])


## How many more of these the materials reach for, after everything that is already on the list.
func affordable(recipe: RecipeData) -> int:
	var most := MAX_QUEUE - queue.size()
	for id: StringName in recipe.ingredients:
		var left := _player.inventory.count(id)
		for q in queue:
			left -= q.ingredients.get(id, 0)
		most = mini(most, left / int(recipe.ingredients[id]))
	return maxi(most, 0)
