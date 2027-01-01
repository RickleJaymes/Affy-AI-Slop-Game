## What the host knows about one of the living, wherever they sit. The dead and the Director look at nothing else.
class_name Survivor

enum {UP, DOWN, DEAD, HANG, WAITING}          ## WAITING: shut in somewhere, to be let out

var pid := 0                                  ## who plays; below zero: the computer does
var who: StringName = &"rick"
var at := Vector3.ZERO
var vel := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var state := UP
var hp := 100.0
var most := 100.0
var low := false                              ## crouching
var gun: StringName = &""
var held_by := 0                              ## the special that has this one
var ignored := 0.0                            ## seconds the dead look through this one
var wanted := 0.0                             ## seconds they all want this one
var ammo := 1.0                               ## share of what can be carried
var medical: StringName = &""
var gadget: StringName = &""
var temp := 0.0
var downs := 0
var shut_in := -1                             ## the place this one waits in to be let out
var dead_for := 0.0
var traits := {}                              ## perks and gear that are always on, see Growth
var node: Node3D                              ## Player or Friend
# The Director's:
var stress := 0.0
var along := 0.0                              ## metres on the way from the start to the exit
var fought := 0.0                             ## seconds since something was at this one
var off_road := 0.0
var last_hurt := -99.0


func is_up() -> bool:
	return state == UP


## Somebody the dead can do something to.
func in_play() -> bool:
	return state == UP or state == DOWN or state == HANG


func able() -> bool:
	return state == UP and held_by == 0


func chest() -> Vector3:
	return at + Vector3(0, 0.6 if state == DOWN else 0.9 if low else 1.25, 0)


func eyes() -> Vector3:
	return at + Vector3(0, 0.8 if state == DOWN else 1.1 if low else 1.62, 0)


func look() -> Vector3:
	return Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3.FORWARD
