## Someone in town who can be talked to: looks, manner, and the one thing they have to say.
class_name NpcData
extends Resource

enum Manner { LOITER, STARE, POINT, HOST }

@export var id: StringName              ## stands at the map marker group "npc_<id>"
@export var display_name := "Someone"
@export_multiline var line := ""        ## empty = says nothing at all
@export var voice: AudioStream
@export var manner := Manner.LOITER
@export var body: CharacterBody
@export var holds := &"mug"             ## in the right hand of a host: mug or fork
@export_range(0, 1) var girth := 0.0    ## how far the arms have to go around the belly
@export var lamp := Color(0, 0, 0, 0)          ## a lamp hangs over them; transparent = none
@export var lamp_flickers := false

@export_group("Colours")
@export var skin := Color(0.72, 0.52, 0.4)
@export var top := Color(0.3, 0.3, 0.3)
@export var bottom := Color(0.2, 0.22, 0.28)
@export var accent := Color(0.62, 0.5, 0.26)    ## straw hat
@export_range(0, 1) var hair_shade := 0.3       ## 0 black, 1 white
@export_range(0, 1) var craze := 0.0            ## how wild the eyes look


static func all() -> Array[NpcData]:
	var list: Array[NpcData] = []
	for id in ["bd", "affy", "old_man", "moist", "bunny", "tdog"]:
		list.append(load("res://resources/npcs/%s.tres" % id))
	return list
