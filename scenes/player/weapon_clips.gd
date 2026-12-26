## Choreography of everything hands do with a weapon: reloads, working a pump or bolt, melee swings.
## Times are shares of the clip (0..1), so the moves always fit the weapon and the character.
## Played by WeaponRig; WeaponHolder decides which clip runs and plays its sounds.
##
## Gun clips:  gun    [time, offset, rotation (pitch, yaw, roll)] added to the held pose, chest space
##             left / right   [time, place, offset, grip]   see `place` and ArmRig.GRIPS
##             old    moment the old magazine leaves the gun      fresh  [appears in the hand, sits in the gun]
##             bolt   [starts back, fully back, (let go,) home]   spin   [from, to] twirl around the finger
##             fresh  of a shotgun: one window per shell          loads  moments a shell counts as loaded
##             open   [from, to] cylinder swung out               sounds [[time, name], ...]
## Swings:     weapon [time, grip position, blade direction, edge direction], twist [time, chest yaw]
class_name WeaponClips

const Z := Vector3.ZERO
## Shotguns that have been run dry start by throwing a shell into the chamber.
const RUN_DRY := {&"shells_start": &"shells_port", &"quad_start": &"quad_port"}
const POUCH_HEIGHT := 0.06                         ## magazine pouch, chest space: how high
const POUCH_ANGLE := 1.0                           ## and how far round to the side of the body

const GUN := {
	# Knocks the empty magazine out with the full one, slaps it home, rips the charging handle.
	&"magazine": {
		"gun": [[0.0, Z, Z], [0.1, Vector3(0.05, 0.06, 0.04), Vector3(0.3, 0.12, 0.3)], [0.26, Vector3(0.05, 0.08, 0.05), Vector3(0.5, 0.18, 0.5)],
				[0.335, Vector3(0.05, 0.07, 0.03), Vector3(0.42, 0.24, 0.56)], [0.37, Vector3(0.07, 0.13, 0.07), Vector3(0.62, -0.06, 0.2)],
				[0.47, Vector3(0.05, 0.08, 0.05), Vector3(0.54, 0.18, 0.5)], [0.515, Vector3(0.05, 0.13, 0.03), Vector3(0.66, 0.16, 0.46)], [0.56, Vector3(0.05, 0.07, 0.05), Vector3(0.5, 0.18, 0.5)],
				[0.6, Vector3(0.05, 0.15, 0.03), Vector3(0.7, 0.14, 0.42)], [0.66, Vector3(0.05, 0.07, 0.03), Vector3(0.34, 0.26, 0.8)], [0.73, Vector3(0.04, 0.08, 0.0), Vector3(0.22, 0.32, 1.05)],
				[0.79, Vector3(0.07, 0.04, 0.12), Vector3(0.42, 0.2, 1.15)], [0.83, Vector3(0.03, 0.09, -0.04), Vector3(0.1, 0.3, 0.75)], [0.9, Vector3(0.02, 0.03, 0.02), Vector3(0.1, 0.1, 0.2)], [1.0, Z, Z]],
		"left": [[0.0, &"grip"], [0.03, &"grip"], [0.12, &"belt"], [0.17, &"belt"], [0.3, &"mag", Vector3(-0.01, -0.03, -0.15), &"side"], [0.335, &"mag", Vector3(0, -0.02, -0.1), &"side"],
				[0.37, &"mag", Vector3(0, -0.02, 0.05), &"side"], [0.45, &"mag", Vector3(0, -0.13, 0.0), &"side"], [0.515, &"mag", Z, &"side"], [0.56, &"mag", Vector3(0, -0.03, 0.0), &"side"],
				[0.6, &"mag", Z, &"side"], [0.62, &"mag", Z, &"side"], [0.72, &"bolt", Vector3(0, -0.012, 0.0), &"over"], [0.79, &"bolt", Vector3(0, -0.012, 0.0), &"over"], [0.825, &"bolt", Vector3(0.01, 0.035, 0.07), &"over"],
				[0.95, &"grip"], [1.0, &"grip"]],
		"old": 0.355, "fresh": [0.15, 0.515], "bolt": [0.725, 0.79, 0.812],
		"sounds": [[0.355, &"mag_out"], [0.515, &"mag_in"], [0.6, &"mag_slap"], [0.73, &"bolt_back"], [0.8, &"bolt_home"]],
	},
	# Bolt locked back first, sticks swapped, and the handle slapped forward at the end.
	&"stick": {
		"gun": [[0.0, Z, Z], [0.07, Vector3(0.03, 0.07, 0.02), Vector3(0.2, 0.3, -0.3)], [0.13, Vector3(0.05, 0.05, 0.09), Vector3(0.35, 0.3, -0.35)], [0.22, Vector3(0.05, 0.09, 0.05), Vector3(0.55, 0.2, 0.4)],
				[0.29, Vector3(0.07, 0.13, 0.06), Vector3(0.75, 0.0, 0.2)], [0.5, Vector3(0.05, 0.09, 0.06), Vector3(0.55, 0.25, 0.45)], [0.575, Vector3(0.05, 0.15, 0.04), Vector3(0.7, 0.2, 0.4)],
				[0.66, Vector3(0.04, 0.08, 0.04), Vector3(0.3, 0.3, -0.1)], [0.75, Vector3(0.03, 0.09, 0.03), Vector3(0.2, 0.35, -0.42)], [0.8, Vector3(0.03, 0.02, -0.01), Vector3(-0.02, 0.35, -0.2)], [0.88, Vector3(0.02, 0.03, 0.02), Vector3(0.1, 0.12, 0.0)], [1.0, Z, Z]],
		"left": [[0.0, &"grip"], [0.07, &"bolt", Vector3(-0.012, 0.0, 0.0), &"side"], [0.135, &"bolt", Vector3(-0.012, 0.0, 0.0), &"side"], [0.23, &"mag", Z, &"side"], [0.27, &"mag", Z, &"side"], [0.31, &"mag", Vector3(-0.15, -0.2, -0.08), &"side"],
				[0.4, &"belt"], [0.45, &"belt"], [0.53, &"mag", Vector3(-0.01, -0.12, 0.0), &"side"], [0.575, &"mag", Z, &"side"], [0.62, &"mag", Z, &"side"], [0.72, &"bolt", Vector3(-0.04, 0.05, -0.02), &"over"], [0.76, &"bolt", Vector3(-0.04, 0.055, 0.0), &"over"],
				[0.8, &"bolt", Vector3(-0.02, -0.03, 0.02), &"over"], [0.93, &"grip"], [1.0, &"grip"]],
		"old": 0.31, "old_in_hand": 0.265, "fresh": [0.42, 0.575], "bolt": [0.075, 0.135, 0.8], "hold_bolt": true,
		"sounds": [[0.08, &"bolt_back"], [0.265, &"mag_out"], [0.575, &"mag_in"], [0.8, &"bolt_slap"]],
	},
	&"pistol": {
		"gun": [[0.0, Z, Z], [0.08, Vector3(0.05, 0.08, 0.1), Vector3(0.5, 0.25, 0.4)], [0.15, Vector3(0.1, 0.12, 0.06), Vector3(0.75, -0.2, -0.75)], [0.34, Vector3(0.05, 0.1, 0.12), Vector3(0.6, 0.35, 0.4)],
				[0.5, Vector3(0.05, 0.09, 0.12), Vector3(0.6, 0.35, 0.42)], [0.54, Vector3(0.05, 0.16, 0.1), Vector3(0.8, 0.3, 0.36)], [0.62, Vector3(0.04, 0.1, 0.1), Vector3(0.3, 0.35, 0.5)], [0.75, Vector3(0.04, 0.08, 0.1), Vector3(0.35, 0.4, 0.6)],
				[0.8, Vector3(0.03, 0.11, -0.03), Vector3(0.05, 0.25, 0.2)], [1.0, Z, Z]],
		"left": [[0.0, &"grip"], [0.05, &"grip"], [0.2, &"belt"], [0.29, &"belt"], [0.46, &"mag", Vector3(-0.01, -0.11, 0.02), &"side"], [0.535, &"mag", Vector3(0, -0.02, 0.0), &"cup"], [0.58, &"mag", Vector3(0, -0.02, 0.0), &"cup"],
				[0.67, &"bolt", Vector3(0, 0.0, 0.0), &"over"], [0.755, &"bolt", Vector3(0, 0.0, 0.0), &"over"], [0.8, &"bolt", Vector3(0.0, 0.03, 0.045), &"over"], [0.95, &"grip"], [1.0, &"grip"]],
		"old": 0.14, "fresh": [0.27, 0.535], "bolt": [0.68, 0.755, 0.775],
		"sounds": [[0.13, &"mag_out"], [0.535, &"mag_in"], [0.68, &"bolt_back"], [0.76, &"bolt_home"]],
	},
	# Thumb one shell after another into the tube; ends with a hard rack.
	&"shells_start": {
		"gun": [[0.0, Z, Z], [0.45, Vector3(0.06, 0.1, 0.02), Vector3(0.75, 0.2, 0.45)], [0.8, Vector3(0.05, 0.07, -0.04), Vector3(0.28, -0.24, 1.4)], [1.0, Vector3(0.05, 0.09, -0.05), Vector3(0.34, -0.27, 1.28)]],
		"left": [[0.0, &"grip"], [0.2, &"grip"], [1.0, &"belt"]],
	},
	# Run dry: racked open, a shell tossed straight into the chamber and the pump slammed shut on it.
	&"shells_port": {
		"gun": [[0.0, Z, Z], [0.13, Vector3(0.05, 0.1, -0.02), Vector3(0.5, 0.15, 0.5)], [0.21, Vector3(0.06, 0.03, 0.11), Vector3(0.62, 0.1, 0.62)], [0.3, Vector3(0.05, 0.08, 0.05), Vector3(0.42, 0.25, 0.95)], [0.5, Vector3(0.05, 0.08, 0.05), Vector3(0.4, 0.28, 1)],
				[0.6, Vector3(0.05, 0.05, 0.05), Vector3(0.34, 0.3, 1.1)], [0.67, Vector3(0.05, 0.09, 0.04), Vector3(0.46, 0.25, 0.85)], [0.78, Vector3(0.05, 0.1, 0.06), Vector3(0.62, 0.2, 0.5)], [0.86, Vector3(0.03, 0.02, -0.08), Vector3(0.16, 0.2, 0.32)], [1.0, Vector3(0.05, 0.09, -0.05), Vector3(0.34, -0.27, 1.28)]],
		"left": [[0.0, &"grip"], [0.24, &"grip"], [0.4, &"belt"], [0.44, &"belt"], [0.56, &"port", Vector3(0.03, 0.07, 0.02), &"over"], [0.61, &"port", Vector3(0.0, 0.012, 0.0), &"over"], [0.74, &"grip"], [0.88, &"grip"], [1.0, &"belt"]],
		"fresh": [[0.42, 0.61]], "loads": [0.61], "bolt": [0.13, 0.21, 0.8, 0.86],
		"sounds": [[0.14, &"pump_back"], [0.6, &"shell_in"], [0.81, &"pump_home"], [0.85, &"mag_slap"]],
	},
	# Three shells to a fist, thumbed in one after another without going back for more: click, click, click.
	&"shells_load": {
		"gun": [[0.0, Vector3(0.05, 0.09, -0.05), Vector3(0.34, -0.27, 1.28)], [0.22, Vector3(0.05, 0.08, -0.04), Vector3(0.32, -0.27, 1.3)], [0.31, Vector3(0.05, 0.125, -0.08), Vector3(0.24, -0.22, 1.4)], [0.41, Vector3(0.05, 0.08, -0.04), Vector3(0.33, -0.27, 1.28)],
				[0.51, Vector3(0.05, 0.13, -0.08), Vector3(0.24, -0.21, 1.42)], [0.61, Vector3(0.05, 0.08, -0.04), Vector3(0.33, -0.27, 1.28)], [0.71, Vector3(0.05, 0.14, -0.09), Vector3(0.22, -0.2, 1.46)], [0.84, Vector3(0.05, 0.08, -0.04), Vector3(0.36, -0.28, 1.26)], [1.0, Vector3(0.05, 0.09, -0.05), Vector3(0.34, -0.27, 1.28)]],
		"left": [[0.0, &"belt"], [0.06, &"belt"], [0.22, &"mag", Vector3(0, -0.055, 0.055), &"pinch"], [0.31, &"mag", Vector3(0, -0.004, -0.03), &"pinch"], [0.41, &"mag", Vector3(0, -0.05, 0.055), &"pinch"], [0.51, &"mag", Vector3(0, -0.004, -0.03), &"pinch"],
				[0.61, &"mag", Vector3(0, -0.05, 0.055), &"pinch"], [0.71, &"mag", Vector3(0, -0.002, -0.035), &"pinch"], [0.94, &"belt"], [1.0, &"belt"]],
		"fresh": [[0.05, 0.3], [0.37, 0.5], [0.57, 0.7]], "loads": [0.31, 0.51, 0.71], "sounds": [[0.3, &"shell_in"], [0.5, &"shell_in"], [0.7, &"shell_in"]],
	},
	# Muzzle to the sky, the gun yanked up against the pump and slammed back down on it.
	&"shells_end": {
		"gun": [[0.0, Vector3(0.05, 0.09, -0.05), Vector3(0.34, -0.27, 1.28)], [0.26, Vector3(0.05, 0.02, 0), Vector3(0.95, 0.12, 0.2)], [0.33, Vector3(0.05, -0.03, 0), Vector3(1.02, 0.1, 0.1)], [0.45, Vector3(0.06, 0.16, 0.03), Vector3(1.15, 0.02, -0.12)], [0.5, Vector3(0.06, 0.165, 0.03), Vector3(1.15, 0.02, -0.12)],
				[0.58, Vector3(0.04, -0.03, -0.03), Vector3(0.72, 0.1, 0.05)], [0.72, Vector3(0.02, 0.05, -0.06), Vector3(-0.06, 0.04, 0)], [0.86, Vector3(0, -0.01, 0.02), Vector3(0.05, 0, 0)], [1.0, Z, Z]],
		"left": [[0.0, &"belt"], [0.24, &"grip"], [1.0, &"grip"]],
		"bolt": [0.33, 0.45, 0.51, 0.58], "sounds": [[0.34, &"pump_back"], [0.52, &"pump_home"], [0.57, &"mag_slap"]],
	},
	# Flipped belly up, two shells at a time.
	&"quad_start": {
		"gun": [[0.0, Z, Z], [0.4, Vector3(0.05, 0.13, 0), Vector3(0.6, 0.25, 1.1)], [0.75, Vector3(0.05, 0.08, -0.04), Vector3(0.26, -0.17, 2.3)], [1.0, Vector3(0.05, 0.1, -0.04), Vector3(0.32, -0.2, 2.1)]],
		"left": [[0.0, &"grip"], [0.15, &"grip"], [1.0, &"belt"]],
	},
	# Run dry: handle ripped back, a shell dropped through the open port, bolt slapped home, gun flipped over.
	&"quad_port": {
		"gun": [[0.0, Z, Z], [0.12, Vector3(0.04, 0.09, 0), Vector3(0.3, 0.3, 0.75)], [0.2, Vector3(0.07, 0.03, 0.12), Vector3(0.48, 0.2, 0.9)], [0.3, Vector3(0.05, 0.08, 0.05), Vector3(0.4, 0.28, 0.95)], [0.48, Vector3(0.05, 0.08, 0.05), Vector3(0.4, 0.28, 1)], [0.57, Vector3(0.05, 0.05, 0.05), Vector3(0.34, 0.3, 1.1)],
				[0.69, Vector3(0.05, 0.11, 0.04), Vector3(0.44, 0.25, 0.8)], [0.74, Vector3(0.05, 0.02, 0.05), Vector3(0.28, 0.3, 1.05)], [0.86, Vector3(0.05, 0.13, 0.03), Vector3(0.4, 0.35, 1.6)], [1.0, Vector3(0.05, 0.1, -0.04), Vector3(0.32, -0.2, 2.1)]],
		"left": [[0.0, &"grip"], [0.11, &"bolt", Vector3(0, 0.012, 0.0), &"over"], [0.21, &"bolt", Vector3(0, 0.012, 0.0), &"over"], [0.38, &"belt"], [0.42, &"belt"], [0.53, &"port", Vector3(0.03, 0.07, 0.02), &"over"], [0.58, &"port", Vector3(0.0, 0.012, 0.0), &"over"],
				[0.69, &"port", Vector3(-0.01, 0.13, 0.0), &"over"], [0.74, &"port", Vector3(-0.005, 0.03, 0.0), &"over"], [0.8, &"port", Vector3(-0.01, 0.06, 0.02), &"over"], [1.0, &"belt"]],
		"fresh": [[0.4, 0.58]], "loads": [0.58], "bolt": [0.12, 0.2, 0.735, 0.77],
		"sounds": [[0.13, &"pump_back"], [0.57, &"shell_in"], [0.74, &"bolt_slap"], [0.77, &"bolt_home"]],
	},
	# Belly up, four shells to a grab: two, and two more.
	&"quad_load": {
		"gun": [[0.0, Vector3(0.05, 0.1, -0.04), Vector3(0.32, -0.2, 2.1)], [0.28, Vector3(0.05, 0.11, -0.04), Vector3(0.32, -0.2, 2.07)], [0.44, Vector3(0.05, 0.055, -0.09), Vector3(0.2, -0.16, 2.23)], [0.56, Vector3(0.05, 0.11, -0.04), Vector3(0.34, -0.21, 2.05)],
				[0.72, Vector3(0.05, 0.05, -0.1), Vector3(0.18, -0.15, 2.27)], [0.86, Vector3(0.05, 0.11, -0.04), Vector3(0.35, -0.21, 2.05)], [1.0, Vector3(0.05, 0.1, -0.04), Vector3(0.32, -0.2, 2.1)]],
		"left": [[0.0, &"belt"], [0.06, &"belt"], [0.27, &"mag", Vector3(0, -0.045, 0.1), &"top"], [0.43, &"mag", Vector3(0, -0.012, -0.05), &"top"], [0.56, &"mag", Vector3(0, -0.045, 0.1), &"top"], [0.71, &"mag", Vector3(0, -0.012, -0.05), &"top"], [0.95, &"belt"], [1.0, &"belt"]],
		"fresh": [[0.05, 0.42], [0.51, 0.7]], "loads": [0.43, 0.71], "sounds": [[0.35, &"shell_in"], [0.42, &"shell_in"], [0.63, &"shell_in"], [0.7, &"shell_in"]],
	},
	# Whipped back upright, handle ripped, gun snapped down to the hip.
	&"quad_end": {
		"gun": [[0.0, Vector3(0.05, 0.1, -0.04), Vector3(0.32, -0.2, 2.1)], [0.2, Vector3(0.05, 0.17, 0), Vector3(0.6, 0.2, 0.9)], [0.32, Vector3(0.05, 0.09, 0.02), Vector3(0.3, 0.3, 0.62)], [0.46, Vector3(0.08, 0.02, 0.15), Vector3(0.62, 0.12, 0.85)], [0.51, Vector3(0.08, 0.02, 0.15), Vector3(0.62, 0.12, 0.85)],
				[0.6, Vector3(0.02, 0.12, -0.08), Vector3(0.04, 0.2, 0.3)], [0.72, Vector3(0.03, 0.05, 0.02), Vector3(0.3, 0.06, -0.12)], [0.86, Vector3(0, -0.01, -0.01), Vector3(-0.06, 0, 0.03)], [1.0, Z, Z]],
		"left": [[0.0, &"belt"], [0.31, &"bolt", Vector3(0, 0.012, 0.0), &"over"], [0.5, &"bolt", Vector3(0, 0.012, 0.0), &"over"], [0.6, &"bolt", Vector3(-0.03, 0.07, 0.05), &"over"], [0.76, &"grip"], [1.0, &"grip"]],
		"bolt": [0.33, 0.46, 0.51, 0.56], "sounds": [[0.34, &"pump_back"], [0.54, &"bolt_home"], [0.77, &"mag_slap"]],
	},
	&"sniper": {
		"gun": [[0.0, Z, Z], [0.12, Vector3(0.04, 0.05, 0.04), Vector3(0.35, 0.15, 0.4)], [0.2, Vector3(0.05, 0.1, 0.05), Vector3(0.5, 0.05, 0.3)], [0.45, Vector3(0.04, 0.05, 0.04), Vector3(0.4, 0.2, 0.45)], [0.52, Vector3(0.04, 0.11, 0.03), Vector3(0.52, 0.16, 0.4)],
				[0.62, Vector3(0.02, 0.05, 0.02), Vector3(0.2, 0.2, 0.0)], [0.76, Vector3(0.03, 0.03, 0.08), Vector3(0.3, 0.1, -0.35)], [0.86, Vector3(0.02, 0.05, -0.02), Vector3(0.12, 0.1, -0.1)], [1.0, Z, Z]],
		"left": [[0.0, &"grip"], [0.03, &"grip"], [0.12, &"mag", Z, &"side"], [0.16, &"mag", Z, &"side"], [0.21, &"mag", Vector3(-0.14, -0.2, -0.05), &"side"], [0.33, &"belt"], [0.38, &"belt"], [0.47, &"mag", Vector3(-0.01, -0.11, 0.0), &"side"],
				[0.52, &"mag", Z, &"cup"], [0.55, &"mag", Z, &"cup"], [0.65, &"grip"], [1.0, &"grip"]],
		"right": [[0.0, &"grip"], [0.6, &"grip"], [0.68, &"bolt", Z, &"side"], [0.86, &"bolt", Z, &"side"], [0.95, &"grip"], [1.0, &"grip"]],
		"old": 0.2, "old_in_hand": 0.15, "fresh": [0.35, 0.52], "bolt": [0.69, 0.76, 0.86],
		"sounds": [[0.15, &"mag_out"], [0.52, &"mag_in"], [0.7, &"bolt_back"], [0.82, &"bolt_home"]],
	},
	# Flicked open, muzzle up and the empties slapped out; muzzle down, speedloader dropped in from above,
	# snapped shut with a turn of the wrist, and a twirl because why not.
	&"cylinder": {
		"gun": [[0.0, Z, Z], [0.06, Vector3(0.02, 0.04, 0.02), Vector3(0.25, 0.1, -0.35)], [0.11, Vector3(0.0, 0.05, 0.0), Vector3(0.45, 0.0, 0.5)], [0.19, Vector3(0.0, 0.06, -0.02), Vector3(1.2, -0.1, 0.25)], [0.225, Vector3(0.0, 0.01, -0.02), Vector3(1.3, -0.1, 0.22)], [0.27, Vector3(0.0, 0.08, -0.02), Vector3(1.15, -0.1, 0.25)],
				[0.4, Vector3(0.02, -0.06, -0.03), Vector3(-0.55, 0.12, 0.3)], [0.52, Vector3(0.02, -0.06, -0.03), Vector3(-0.6, 0.12, 0.32)], [0.565, Vector3(0.02, -0.09, -0.03), Vector3(-0.66, 0.12, 0.34)], [0.62, Vector3(0.02, -0.05, -0.03), Vector3(-0.5, 0.12, 0.4)], [0.68, Vector3(0.02, 0.03, -0.03), Vector3(0.05, 0.1, 0.65)],
				[0.725, Vector3(0.0, 0.05, -0.06), Vector3(0.1, -0.05, -0.45)], [0.78, Vector3(0.0, 0.03, -0.06), Vector3(0.12, 0.0, 0.0)], [0.92, Vector3(0.0, 0.02, -0.04), Vector3(0.1, 0.0, 0.0)], [1.0, Z, Z]],
		"left": [[0.0, &"grip"], [0.04, &"grip"], [0.15, &"front", Vector3(-0.02, 0.0, -0.09), &"slap"], [0.19, &"front", Vector3(-0.02, 0.0, -0.07), &"slap"], [0.225, &"front", Vector3(-0.02, 0.0, 0.0), &"slap"], [0.27, &"front", Vector3(-0.03, 0.0, -0.06), &"slap"], [0.36, &"belt"], [0.4, &"belt"],
				[0.5, &"mag", Vector3(-0.034, 0.0, 0.12), &"feed"], [0.565, &"mag", Vector3(-0.034, 0.0, 0.045), &"feed"], [0.6, &"mag", Vector3(-0.034, 0.0, 0.05), &"feed"], [0.68, &"mag", Vector3(-0.13, -0.02, 0.1), &"feed"], [0.8, &"grip", Vector3(-0.12, -0.06, -0.02)], [0.95, &"grip"], [1.0, &"grip"]],
		"open": [0.07, 0.725], "fresh": [0.38, 0.58], "spin": [0.76, 0.92],
		"sounds": [[0.08, &"cylinder"], [0.225, &"casings"], [0.56, &"mag_in"], [0.72, &"mag_slap"]],
	},
	# Both magazines flicked away, fresh ones slammed in against the hips, both slides snapped home.
	&"dual": {
		"gun": [[0.0, Z, Z], [0.08, Vector3(0.02, 0.1, 0.08), Vector3(0.7, -0.2, 0.2)], [0.15, Vector3(0.06, 0.12, 0.04), Vector3(0.9, -0.4, -0.9)], [0.3, Vector3(0.0, -0.26, 0.2), Vector3(0.2, 0.0, -0.1)], [0.4, Vector3(0.0, -0.2, 0.2), Vector3(0.1, 0.0, -0.1)],
				[0.45, Vector3(0.0, -0.3, 0.2), Vector3(0.1, 0.0, -0.1)], [0.6, Vector3(-0.07, 0.06, 0.1), Vector3(0.5, 0.5, 0.6)], [0.68, Vector3(-0.09, 0.05, 0.1), Vector3(0.5, 0.75, 0.75)], [0.74, Vector3(0.05, 0.08, 0.04), Vector3(0.35, -0.1, -0.1)], [0.92, Vector3(0.0, 0.03, 0.03), Vector3(0.1, 0.0, 0.0)], [1.0, Z, Z]],
		"old": 0.14, "fresh": [0.44, 0.445], "bolt": [0.62, 0.69, 0.725], "spin": [0.76, 0.93], "both": true,
		"sounds": [[0.14, &"mag_out"], [0.445, &"mag_in"], [0.63, &"bolt_back"], [0.72, &"bolt_home"]],
	},
	&"box": {
		"gun": [[0.0, Z, Z], [0.08, Vector3(0.04, 0.05, 0.03), Vector3(0.2, 0.25, 0.8)], [0.15, Vector3(0.06, 0.02, 0.1), Vector3(0.35, 0.2, 0.9)], [0.27, Vector3(0.05, 0.06, 0.05), Vector3(0.35, 0.2, 0.35)], [0.34, Vector3(0.07, 0.12, 0.06), Vector3(0.55, 0.0, 0.15)],
				[0.55, Vector3(0.05, 0.06, 0.05), Vector3(0.4, 0.2, 0.4)], [0.64, Vector3(0.05, 0.13, 0.04), Vector3(0.52, 0.18, 0.35)], [0.75, Vector3(0.04, 0.1, 0.03), Vector3(0.25, 0.25, 0.25)], [0.79, Vector3(0.04, 0.02, 0.03), Vector3(0.1, 0.25, 0.2)], [0.88, Vector3(0.03, 0.05, 0.05), Vector3(0.2, 0.2, 0.2)], [1.0, Z, Z]],
		"left": [[0.0, &"grip"], [0.08, &"bolt", Vector3(0, -0.012, 0.0), &"over"], [0.16, &"bolt", Vector3(0, -0.012, 0.0), &"over"], [0.26, &"mag", Vector3(-0.03, 0.0, 0), &"side"], [0.31, &"mag", Vector3(-0.03, 0.0, 0), &"side"], [0.37, &"mag", Vector3(-0.2, -0.2, -0.05), &"side"], [0.45, &"belt"], [0.5, &"belt"],
				[0.59, &"mag", Vector3(-0.04, -0.12, 0), &"cup"], [0.64, &"mag", Vector3(0, 0.0, 0), &"cup"], [0.68, &"mag", Vector3(0, 0.0, 0), &"cup"], [0.75, &"gun", Vector3(-0.02, 0.15, -0.03), &"over"], [0.79, &"gun", Vector3(-0.01, 0.075, -0.03), &"over"], [0.94, &"grip"], [1.0, &"grip"]],
		"old": 0.37, "old_in_hand": 0.3, "fresh": [0.47, 0.64], "bolt": [0.09, 0.16, 0.2],
		"sounds": [[0.1, &"bolt_back"], [0.19, &"bolt_home"], [0.3, &"mag_out"], [0.64, &"mag_in"], [0.79, &"bolt_slap"]],
	},
	# Nose down, string hauled back with both hands, bolt laid in the groove.
	&"crossbow": {
		"gun": [[0.0, Z, Z], [0.14, Vector3(0.0, -0.06, 0.0), Vector3(-0.75, 0.1, 0.0)], [0.2, Vector3(0.0, -0.08, -0.02), Vector3(-0.8, 0.1, 0.0)], [0.45, Vector3(0.0, 0.0, 0.03), Vector3(-0.7, 0.1, 0.0)], [0.6, Vector3(0.02, 0.03, 0.04), Vector3(0.0, 0.25, 0.35)], [0.8, Vector3(0.02, 0.04, 0.04), Vector3(0.05, 0.25, 0.35)], [1.0, Z, Z]],
		"left": [[0.0, &"grip"], [0.17, &"bolt", Vector3(-0.045, 0.0, 0.0), &"over"], [0.45, &"bolt", Vector3(-0.045, 0.0, 0.0), &"over"], [0.58, &"belt"], [0.63, &"belt"], [0.76, &"mag", Vector3(-0.01, 0.05, 0.06), &"pinch"], [0.83, &"mag", Vector3(0, 0.012, 0.0), &"pinch"], [0.96, &"grip"], [1.0, &"grip"]],
		"right": [[0.0, &"grip"], [0.05, &"grip"], [0.17, &"bolt", Vector3(0.045, 0.0, 0.0), &"over"], [0.45, &"bolt", Vector3(0.045, 0.0, 0.0), &"over"], [0.56, &"grip"], [1.0, &"grip"]],
		"fresh": [0.6, 0.82], "string": [0.2, 0.44], "sounds": [[0.22, &"string_creak"], [0.44, &"dry_fire"], [0.82, &"shell_in"]],
	},
	# An arrow out of the belt, onto the string, and back to the cheek.
	&"bow": {
		"gun": [[0.0, Z, Z], [0.18, Vector3(0.0, -0.1, 0.02), Vector3(-0.25, 0.25, 0.1)], [0.5, Vector3(0.0, -0.08, 0.02), Vector3(-0.2, 0.2, 0.1)], [0.62, Vector3(0.0, -0.05, 0.0), Vector3(-0.1, 0.12, 0.05)], [0.92, Vector3(0.0, 0.01, 0.01), Vector3(0.02, 0.0, 0.0)], [1.0, Z, Z]],
		"left": [[0.0, &"grip"], [1.0, &"grip"]],
		"right": [[0.0, &"grip"], [0.2, &"belt"], [0.3, &"belt"], [0.5, &"bolt", Vector3(0.0, 0.0, -0.245), &"pinch"], [0.58, &"bolt", Vector3(0.0, 0.0, -0.245), &"pinch"], [0.9, &"grip"], [1.0, &"grip"]],
		"nocked": 0.48, "string": [0.58, 0.9], "sounds": [[0.2, &"shell_in"], [0.6, &"bow_draw"]],
	},
	# --- between shots
	&"pump": {
		"gun": [[0.0, Z, Z], [0.25, Vector3(0, 0.01, 0.0), Vector3(0.1, 0.0, -0.06)], [0.5, Vector3(0, -0.01, 0.045), Vector3(0.14, 0.02, -0.1)], [0.72, Vector3(0, 0.012, -0.02), Vector3(0.03, 0.0, 0.02)], [1.0, Z, Z]],
		"left": [[0.0, &"grip"], [1.0, &"grip"]], "bolt": [0.2, 0.48, 0.7], "casing": 0.46, "sounds": [[0.2, &"pump_back"], [0.52, &"pump_home"]],
	},
	&"bolt_action": {
		"gun": [[0.0, Z, Z], [0.2, Vector3(0, 0.0, 0.0), Vector3(0.05, 0.0, 0.05)], [0.45, Vector3(0.01, -0.01, 0.05), Vector3(0.12, -0.03, -0.12)], [0.65, Vector3(0, 0.0, -0.01), Vector3(0.03, 0.0, 0.0)], [1.0, Z, Z]],
		"left": [[0.0, &"grip"], [1.0, &"grip"]],
		"right": [[0.0, &"grip"], [0.08, &"grip"], [0.24, &"bolt", Z, &"side"], [0.68, &"bolt", Z, &"side"], [0.86, &"grip"], [1.0, &"grip"]],
		"bolt": [0.26, 0.45, 0.66], "casing": 0.42, "sounds": [[0.26, &"bolt_back"], [0.56, &"bolt_home"]],
	},
}

## Melee, alternating within a weapon's combo. `hit` lands at the weapon's hit_time whatever the clip says.
const SWINGS := {
	&"slash": {
		"weapon": [[0.0, Vector3(0.22, 0.14, -0.3), Vector3(0.1, 0.8, -0.6), Vector3(-0.2, -0.5, -0.8)], [0.24, Vector3(0.38, 0.6, 0.0), Vector3(0.5, 0.7, 0.55), Vector3(0.2, 0.5, -0.8)], [0.4, Vector3(0.18, 0.44, -0.45), Vector3(0.35, 0.05, -1.0), Vector3(-1, -0.2, -0.3)],
				[0.55, Vector3(-0.12, 0.26, -0.4), Vector3(-0.9, -0.25, -0.45), Vector3(-0.4, -0.2, 0.9)], [0.7, Vector3(-0.15, 0.2, -0.3), Vector3(-0.95, -0.2, 0.0), Vector3(0, -0.3, 1)], [1.0, Vector3(0.22, 0.14, -0.3), Vector3(0.1, 0.8, -0.6), Vector3(-0.2, -0.5, -0.8)]],
		"twist": [[0.0, 0.0], [0.24, -0.6], [0.5, 0.55], [0.7, 0.5], [1.0, 0.0]],
	},
	&"backhand": {
		"weapon": [[0.0, Vector3(0.22, 0.14, -0.3), Vector3(0.1, 0.8, -0.6), Vector3(-0.2, -0.5, -0.8)], [0.24, Vector3(-0.16, 0.52, -0.25), Vector3(-0.75, 0.5, 0.35), Vector3(-0.4, 0.2, -0.9)], [0.4, Vector3(0.05, 0.42, -0.48), Vector3(-0.3, 0.05, -1.0), Vector3(1, -0.15, -0.3)],
				[0.55, Vector3(0.36, 0.3, -0.3), Vector3(0.9, -0.15, -0.4), Vector3(0.4, -0.2, 0.9)], [0.7, Vector3(0.38, 0.25, -0.2), Vector3(0.95, 0.0, 0.1), Vector3(0, -0.2, 1)], [1.0, Vector3(0.22, 0.14, -0.3), Vector3(0.1, 0.8, -0.6), Vector3(-0.2, -0.5, -0.8)]],
		"twist": [[0.0, 0.0], [0.24, 0.6], [0.5, -0.45], [0.7, -0.4], [1.0, 0.0]],
	},
	&"chop": {
		"weapon": [[0.0, Vector3(0.22, 0.14, -0.3), Vector3(0.1, 0.8, -0.6), Vector3(-0.2, -0.5, -0.8)], [0.26, Vector3(0.26, 0.78, 0.0), Vector3(0.05, 0.45, 0.9), Vector3(0, 0.9, -0.4)], [0.42, Vector3(0.12, 0.5, -0.46), Vector3(0, 0.25, -1.0), Vector3(0, -1, -0.25)],
				[0.55, Vector3(0.06, 0.12, -0.42), Vector3(-0.05, -0.75, -0.65), Vector3(0, -0.65, 0.75)], [0.7, Vector3(0.06, 0.1, -0.38), Vector3(-0.05, -0.75, -0.6), Vector3(0, -0.6, 0.75)], [1.0, Vector3(0.22, 0.14, -0.3), Vector3(0.1, 0.8, -0.6), Vector3(-0.2, -0.5, -0.8)]],
		"twist": [[0.0, 0.0], [0.26, -0.35], [0.5, 0.2], [0.7, 0.2], [1.0, 0.0]], "bow": 0.45,
	},
	&"swing": {               # both hands, from the right
		"weapon": [[0.0, Vector3(0.12, 0.2, -0.33), Vector3(-0.35, 0.85, -0.4), Vector3(-0.3, -0.4, -0.8)], [0.27, Vector3(0.24, 0.5, -0.12), Vector3(0.7, 0.55, 0.5), Vector3(0.6, 0.0, -0.8)], [0.42, Vector3(0.12, 0.38, -0.42), Vector3(0.4, 0.05, -1.0), Vector3(-1, 0, -0.35)],
				[0.57, Vector3(-0.1, 0.32, -0.36), Vector3(-0.95, 0.05, -0.35), Vector3(-0.3, 0, 0.95)], [0.72, Vector3(-0.12, 0.4, -0.28), Vector3(-0.85, 0.3, 0.4), Vector3(0.4, 0, 0.9)], [1.0, Vector3(0.12, 0.2, -0.33), Vector3(-0.35, 0.85, -0.4), Vector3(-0.3, -0.4, -0.8)]],
		"twist": [[0.0, 0.0], [0.27, -0.85], [0.52, 0.7], [0.72, 0.75], [1.0, 0.0]],
	},
	&"swing_back": {
		"weapon": [[0.0, Vector3(0.12, 0.2, -0.33), Vector3(-0.35, 0.85, -0.4), Vector3(-0.3, -0.4, -0.8)], [0.27, Vector3(-0.1, 0.48, -0.2), Vector3(-0.75, 0.55, 0.45), Vector3(-0.6, 0.0, -0.8)], [0.42, Vector3(0.04, 0.38, -0.42), Vector3(-0.35, 0.05, -1.0), Vector3(1, 0, -0.35)],
				[0.57, Vector3(0.26, 0.34, -0.3), Vector3(0.95, 0.1, -0.35), Vector3(0.3, 0, 0.95)], [0.72, Vector3(0.28, 0.4, -0.2), Vector3(0.85, 0.35, 0.35), Vector3(-0.4, 0, 0.9)], [1.0, Vector3(0.12, 0.2, -0.33), Vector3(-0.35, 0.85, -0.4), Vector3(-0.3, -0.4, -0.8)]],
		"twist": [[0.0, 0.0], [0.27, 0.8], [0.52, -0.6], [0.72, -0.65], [1.0, 0.0]],
	},
	&"thrust": {              # both hands on a long shaft, straight ahead
		"weapon": [[0.0, Vector3(0.2, 0.16, -0.16), Vector3(-0.2, 0.42, -0.9), Vector3(0, -0.9, -0.4)], [0.3, Vector3(0.24, 0.26, 0.06), Vector3(-0.12, 0.06, -1.0), Vector3(0, -1, -0.1)], [0.45, Vector3(0.1, 0.34, -0.42), Vector3(-0.05, 0.02, -1.0), Vector3(0, -1, 0)],
				[0.58, Vector3(0.08, 0.34, -0.46), Vector3(-0.03, 0.0, -1.0), Vector3(0, -1, 0)], [0.76, Vector3(0.2, 0.26, -0.05), Vector3(-0.1, 0.12, -1.0), Vector3(0, -1, -0.1)], [1.0, Vector3(0.2, 0.16, -0.16), Vector3(-0.2, 0.42, -0.9), Vector3(0, -0.9, -0.4)]],
		"twist": [[0.0, -0.25], [0.3, -0.75], [0.5, 0.35], [0.62, 0.35], [1.0, -0.25]], "bow": 0.2,
	},
	&"quiet": {               # around somebody from behind: into the side of the neck, and again
		"weapon": [[0.0, Vector3(0.24, 0.16, -0.28), Vector3(0.1, 0.7, -0.7), Vector3(-0.2, -0.5, -0.8)], [0.24, Vector3(0.36, 0.52, -0.1), Vector3(-0.45, 0.15, -0.9), Vector3(0, -1, -0.2)], [0.36, Vector3(0.17, 0.47, -0.5), Vector3(-0.85, 0.1, -0.5), Vector3(0, -1, -0.2)],
				[0.6, Vector3(0.15, 0.44, -0.5), Vector3(-0.95, -0.05, -0.35), Vector3(0, -1, -0.2)], [0.8, Vector3(0.32, 0.3, -0.24), Vector3(-0.2, 0.3, -0.9), Vector3(0, -0.8, -0.5)], [1.0, Vector3(0.24, 0.16, -0.28), Vector3(0.1, 0.7, -0.7), Vector3(-0.2, -0.5, -0.8)]],
		"twist": [[0.0, 0.0], [0.24, -0.4], [0.36, 0.3], [0.6, 0.35], [1.0, 0.0]],
	},
	&"stab": {                # short blade, underhand into the neck
		"weapon": [[0.0, Vector3(0.22, 0.14, -0.3), Vector3(0.1, 0.8, -0.6), Vector3(-0.2, -0.5, -0.8)], [0.28, Vector3(0.3, 0.3, 0.02), Vector3(0.0, 0.25, -1.0), Vector3(0, -1, -0.2)], [0.44, Vector3(0.1, 0.5, -0.48), Vector3(-0.15, 0.25, -1.0), Vector3(0, -1, -0.2)],
				[0.56, Vector3(0.08, 0.5, -0.5), Vector3(-0.2, 0.2, -1.0), Vector3(0, -1, -0.2)], [0.74, Vector3(0.24, 0.3, -0.2), Vector3(0.0, 0.5, -0.9), Vector3(0, -0.8, -0.5)], [1.0, Vector3(0.22, 0.14, -0.3), Vector3(0.1, 0.8, -0.6), Vector3(-0.2, -0.5, -0.8)]],
		"twist": [[0.0, 0.0], [0.28, -0.55], [0.5, 0.45], [0.62, 0.4], [1.0, 0.0]],
	},
	&"smash": {
		"weapon": [[0.0, Vector3(0.12, 0.2, -0.33), Vector3(-0.35, 0.85, -0.4), Vector3(-0.3, -0.4, -0.8)], [0.34, Vector3(0.1, 0.78, -0.12), Vector3(0.05, 0.3, 1.0), Vector3(0, 1, -0.3)], [0.47, Vector3(0.05, 0.55, -0.42), Vector3(0, 0.35, -1.0), Vector3(0, -1, -0.3)],
				[0.58, Vector3(0.04, 0.1, -0.42), Vector3(0, -0.8, -0.6), Vector3(0, -0.6, 0.8)], [0.76, Vector3(0.04, 0.08, -0.4), Vector3(0, -0.82, -0.55), Vector3(0, -0.55, 0.8)], [1.0, Vector3(0.12, 0.2, -0.33), Vector3(-0.35, 0.85, -0.4), Vector3(-0.3, -0.4, -0.8)]],
		"twist": [[0.0, 0.0], [0.34, -0.2], [0.55, 0.12], [0.76, 0.1], [1.0, 0.0]], "bow": 0.7,
	},
}


static func has(clip: StringName) -> bool:
	return GUN.has(clip)


## [position, rotation] added to the held pose.
static func gun_offset(clip: StringName, u: float) -> Array[Vector3]:
	var keys: Array = GUN[clip].gun
	var i := segment(keys, u)
	var t := blend(keys, i, u)
	return [(keys[i][1] as Vector3).lerp(keys[i + 1][1], t), (keys[i][2] as Vector3).lerp(keys[i + 1][2], t)]


## How far back the bolt, slide or pump is, 0..1.
static func bolt(clip: StringName, u: float) -> float:
	var t: Array = GUN[clip].get("bolt", [])
	if t.is_empty() or u <= t[0] or u >= t[-1]:
		return 0.0
	if u < t[1]:
		return smoothstep(t[0], t[1], u)
	if t.size() > 3:
		return 1.0 - smoothstep(t[2], t[3], u)
	return 1.0 if GUN[clip].has("hold_bolt") else 1.0 - (u - t[1]) / (t[2] - t[1])


## True while the left hand carries something new for the gun.
static func carries(clip: StringName, u: float) -> bool:
	var t: Array = GUN[clip].get("fresh", [])
	if t.is_empty():
		return false
	return t.any(func(w: Array) -> bool: return u >= w[0] and u < w[1]) if t[0] is Array else u >= t[0] and u < t[1]


## 0..1 over a [from, to] window of the clip; 0 before and after unless `keep`.
static func window(clip: StringName, id: String, u: float) -> float:
	var t: Array = GUN[clip].get(id, [])
	return 0.0 if t.is_empty() or u <= t[0] or u >= t[1] else (u - t[0]) / (t[1] - t[0])


static func segment(keys: Array, u: float) -> int:
	for i in range(keys.size() - 2, -1, -1):
		if u >= keys[i][0]:
			return i
	return 0


static func blend(keys: Array, i: int, u: float) -> float:
	return smoothstep(keys[i][0], keys[i + 1][0], u)


## Pose of a melee weapon in chest space during a swing (`u` 0..1); u = 0 is the resting pose.
static func swing_pose(clip: StringName, u: float) -> Transform3D:
	var keys: Array = SWINGS[clip].weapon
	var i := segment(keys, u)
	var t := _swing_blend(keys, i, u)
	var a := _aim(keys[i][2], keys[i][3]).get_rotation_quaternion()
	var b := _aim(keys[i + 1][2], keys[i + 1][3]).get_rotation_quaternion()
	# Along an arc rather than a straight line, so the blade sweeps.
	var pos := (keys[i][1] as Vector3).lerp(keys[i + 1][1], t)
	return Transform3D(Basis(a.slerp(b, t)), pos)


static func swing_twist(clip: StringName, u: float) -> float:
	var keys: Array = SWINGS[clip].twist
	var i := segment(keys, u)
	return lerpf(keys[i][1], keys[i + 1][1], blend(keys, i, u))


## The strike itself runs at full speed through the middle keys.
static func _swing_blend(keys: Array, i: int, u: float) -> float:
	var t := clampf((u - keys[i][0]) / (keys[i + 1][0] - keys[i][0]), 0.0, 1.0)
	match i:
		0: return smoothstep(0.0, 1.0, t)
		1: return t * t
		2: return t
		3: return ease(t, 0.4)
	return smoothstep(0.0, 1.0, t)


## Blade up its +Y, edge toward its -Z.
static func _aim(blade: Vector3, edge: Vector3) -> Basis:
	var y := blade.normalized()
	var z := -(edge - y * y.dot(edge)).normalized()
	return Basis(y.cross(z), y, z)
