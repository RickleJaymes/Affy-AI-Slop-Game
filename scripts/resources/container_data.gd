## A kind of lootable container (crate, fridge, medical box...). Instances: resources/containers/.
class_name ContainerData
extends Resource

@export var display_name := "Crate"
@export var loot: LootTable
@export var slots := 12
@export var search_time := 0.7        ## seconds holding Interact the first time
@export var open_noise := 5.0         ## metres it is heard when somebody goes through it
@export var restock_chance := 0.5     ## chance to refill after each cleared wave

@export_group("Looks")
@export var size := Vector3(1.0, 0.7, 0.7)
@export var color := Color(0.45, 0.33, 0.2)
@export var accent := Color(0.25, 0.2, 0.15)
@export var metallic := 0.0
@export var banded := false             ## a chest with iron bands, see LootContainer
@export var stencil := ""              ## painted on the front

## True: a lid on top swings up. False: a door on the front swings open.
@export var top_lid := true
@export var surface: StringName = &"wood"
