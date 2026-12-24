## Data for one kind of car. Instances: resources/vehicles/.
class_name VehicleData
extends Resource

@export var id: StringName
@export var display_name := "Car"
@export var model: Mesh
@export var size := Vector3(1.8, 1.45, 4.5)
@export var axle := 1.36                   ## front and rear wheels are this far from the middle
@export var track := 0.76                  ## and this far to the side
@export var wheel_radius := 0.325

@export_group("Driving")
@export var top_speed := 21.0              ## metres per second
@export var reverse_speed := 7.0
@export var acceleration := 7.0
@export var grip := 7.0                    ## how quickly sliding sideways stops
@export var steer_deg := 34.0
@export var mass := 1.0                    ## 1 = a sedan; heavy ones lose less speed to what they hit

@export_group("Upkeep")
@export var hull := 420.0
@export var tank := 40.0                   ## litres
@export var thirst := 15.0                 ## litres per kilometre

@export_group("Fittings")
@export var seat := Vector3(-0.4, 0.45, 0.1)
@export var roof := Vector3(0, 1.45, 0.2)  ## where a turret goes
@export var lamp := Vector3(0.62, 0.72, -2.2)
@export var siren := false
@export var trunk: ContainerData


static func find(id_: StringName) -> VehicleData:
	return load("res://resources/vehicles/%s.tres" % id_)
