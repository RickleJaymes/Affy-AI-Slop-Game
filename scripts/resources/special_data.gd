## The trick of a special infected: what it does, from how far, and how much warning it gives.
class_name SpecialData
extends Resource

enum Kind {
	SPIT,      ## lobs acid that eats at whoever stands in it
	POUNCE,    ## leaps at the player
	WAIL,      ## screams for more and whips up everything around it
	BURST,     ## blows itself up; does the same when killed
	CHARGE,    ## runs the player down in a straight line
	SLAM,      ## pounds the ground when close, charges from further away
}

@export var kind := Kind.SPIT
@export var min_range := 0.0
@export var max_range := 12.0
@export var windup := 0.8            ## warning before it happens
@export var recovery := 0.7
@export var cooldown := 6.0
@export var power := 20.0            ## damage
@export var radius := 2.0
@export var reinforcements := 0
