## On its knees over something on the ground, busy with both hands. It hears less, sees nothing but its meal, and
## has its back to somebody.
class_name ZombieFeedState
extends ZombieState


func enter(z: Zombie) -> void:
	z.stop()


func think(z: Zombie, _delta: float) -> void:
	notice_player(z)


func tick(z: Zombie, delta: float) -> void:
	z.model.pose_feed(z.state_time, clampf(z.alarm * 2.0, 0.0, 1.0), delta)
