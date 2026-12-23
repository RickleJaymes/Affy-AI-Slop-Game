## How somebody carries themselves: posture, walk and restlessness. Angles in radians, lengths in metres.
class_name MotionStyle
extends Resource

@export_group("Posture")
@export var hunch := 0.0           ## upper body bent forward, the head makes up for most of it
@export var chin := 0.0            ## head hangs down (+) or is held high (-)
@export var tilt := 0.0            ## head to one side
@export var stance := 0.1          ## half the distance between the feet
@export var toes_out := 0.12
@export var knees := 0.012         ## how far the hips sit below straight legs
@export var arms_out := 0.0        ## arms held away from the body

@export_group("Walk")
@export var cadence := 1.0         ## more = quicker, shorter steps
@export var track := 0.07          ## half the width of the trail; small = one foot before the other
@export var sway := 0.05           ## hips drop to the side with every step
@export var twist := 0.12          ## hips turn with the legs
@export var swagger := 0.0         ## shoulders roll along
@export var bounce := 1.0
@export var lift := 1.0            ## how high the feet come up; low = shuffling
@export var arm_swing := 1.0
@export var limp := 0.0            ## one leg spares itself

@export_group("Standing")
@export var breath := 1.0          ## speed
@export var shift := 0.03          ## how far the weight moves onto one leg
@export var shift_every := 6.0     ## seconds
@export var nerves := 0.0          ## darting looks, twitches
