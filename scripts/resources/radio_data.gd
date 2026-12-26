## What Nora says on the radio besides the campaign. They are said in this order: she gets worse.
## Spoken versions are made by tools/art/radio.py. (No PackedStringArray in data files: the export empties them.)
class_name RadioData
extends Resource

@export var mornings: Array[String] = []
@export var nights: Array[String] = []
@export var wounded: Array[String] = []
@export var bitten: Array[String] = []
@export var quiet: Array[String] = []          ## when nothing happens for a while
@export var noise: Array[String] = []          ## somebody was too loud
