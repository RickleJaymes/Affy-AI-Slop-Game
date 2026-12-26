## Automated test of what a generator feeds.
## Run: godot --headless --fixed-fps 60 --path . -- --power-test
extends "res://tools/test_base.gd"

const WALKER := preload("res://resources/zombies/walker.tres")
const LANE := Vector3(56, 0.05, 14)        ## open ground

var _manager: ZombieManager


func _run() -> void:
	seed(9)
	_manager = get_parent().get_node("Zombies")
	while not _manager.is_ready_to_spawn():
		await get_tree().physics_frame
	await _wait(0.5)
	_player.role.choose(CharacterData.all()[0])
	await _test_power()



func _go(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await get_tree().physics_frame


func _test_power() -> void:
	_manager.despawn_all()
	var root := get_tree().get_first_node_in_group("structure_root")
	var make := func(id: StringName, at: Vector3) -> Structure:
		return Structure.spawn(root, Items.get_item(id).structure, Transform3D(Basis.IDENTITY, LANE + at))
	var gen := make.call(&"generator", Vector3(-6, 0, 0)) as GeneratorStructure
	var lamp := make.call(&"floodlight", Vector3(-3, 0, 0)) as PoweredStructure
	var fence := make.call(&"wire_fence", Vector3(0, 0, -6)) as PoweredStructure
	for x: float in [-2.0, 2.0]:
		make.call(&"wire_fence", Vector3(x, 0, -6))
	var far := make.call(&"floodlight", Vector3(0, 0, -30)) as PoweredStructure
	await _go(LANE + Vector3(-6, 0.05, 2.0))
	await _wait(1.0)
	_check(not lamp.live and not fence.live, "nothing works without power")
	await _aim_at(gen.global_position + Vector3.UP * 0.5)
	await _wait(0.2)
	await _tap("interact")
	await _wait(1.0)
	_check(gen.running and lamp.live and lamp._lamp.visible and fence.live, "E starts the generator, lamp and fence come on")
	_check(not far.live, "but not the ones too far away")
	await _go(LANE + Vector3(0, 0.05, -3.0))
	var gas := gen.fuel
	var z := _manager.spawn(WALKER, fence.global_position + Vector3(0, 0, -2.5), true)
	await _wait(8.0)
	_check(not z.is_alive() or z.health.health < z.health.max_health - 60.0, "the fence cooks what touches it")
	_check(gen.fuel < gas - 0.1 and gen.fuel > gas - 0.6, "and all of it takes gas, though not much (%.2f litres)" % (gas - gen.fuel))
	_check(z.global_position.z < fence.global_position.z or not z.is_alive(), "nobody gets through")
	_player.inventory.add(Items.stack(&"gas_can", 1))
	gen.fuel = 5.0
	gen._pour(_player)
	_check(gen.fuel == 25.0, "a can fills it up")
	var state := gen.save_state()
	var again := Structure.spawn(root, gen.data, Transform3D(Basis.IDENTITY, LANE + Vector3(-9, 0, 0))) as GeneratorStructure
	again.load_state(state, _player.role)
	_check(again.running and again.fuel == 25.0, "it goes on where it was saved")
	again.queue_free()
	gen.fuel = 0.01
	await _wait(1.6)
	_check(not gen.running and not lamp.live and not lamp._lamp.visible, "an empty one turns everything off")
	for s: Node in [gen, lamp, fence, far]:
		s.queue_free()
