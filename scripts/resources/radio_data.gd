## What Wren says on the radio besides the story: one line per morning, and a few for other moments.
## Spoken versions are made by tools/art/radio.py. (No PackedStringArray in data files: the export empties them.)
class_name RadioData
extends Resource

@export var mornings: Array[String] = []       ## index 0 = day 1
@export var nights: Array[String] = []         ## index 0 = the first night
@export var wounded: Array[String] = []
@export var quiet: Array[String] = []          ## when nothing happens for a while
@export var landed: Array[String] = []         ## the helicopter is down and she is on board
