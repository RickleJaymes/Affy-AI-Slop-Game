## Something thrown from the quick bar: a blast, a pool of fire, or just something that makes a noise far away.
class_name ThrownData
extends Resource

enum Kind { BLAST, FIRE, DECOY }

@export var kind := Kind.BLAST
@export var damage := 200.0          ## blast damage, or damage per second of standing in the fire
@export var radius := 6.0
@export var fuse := 3.0              ## seconds until it goes off; fire bottles burst on impact
@export var burn_time := 8.0
@export var lure := 0.0              ## noise radius of its beeping, 0 = quiet
