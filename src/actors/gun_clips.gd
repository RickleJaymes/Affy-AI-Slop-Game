## What the hands do with a gun: reloads, and working a pump, bolt or lever. Times are shares of the clip, so the moves
## fit any reload time. Comes from the earlier open-town game (branch `main`).
##
## gun          [time, offset, rotation (pitch, yaw, roll)] added to the held pose, chest space
## left, right  [time, place, offset, grip]: places are points of the gun, or "belt"
## old          when the old magazine leaves the gun       fresh  [appears in the hand, sits in the gun]
## bolt         [starts back, fully back, (let go,) home]  loads  moments a shell counts as loaded
## open         [from, to] cylinder swung out, barrel broken open
class_name GunClips

const Z := Vector3.ZERO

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
		"sounds": [[0.08, &"cylinder"], [0.225, &"cylinder"], [0.56, &"mag_in"], [0.72, &"mag_slap"]],
	},
	&"box": {
		"gun": [[0.0, Z, Z], [0.08, Vector3(0.04, 0.05, 0.03), Vector3(0.2, 0.25, 0.8)], [0.15, Vector3(0.06, 0.02, 0.1), Vector3(0.35, 0.2, 0.9)], [0.27, Vector3(0.05, 0.06, 0.05), Vector3(0.35, 0.2, 0.35)], [0.34, Vector3(0.07, 0.12, 0.06), Vector3(0.55, 0.0, 0.15)],
				[0.55, Vector3(0.05, 0.06, 0.05), Vector3(0.4, 0.2, 0.4)], [0.64, Vector3(0.05, 0.13, 0.04), Vector3(0.52, 0.18, 0.35)], [0.75, Vector3(0.04, 0.1, 0.03), Vector3(0.25, 0.25, 0.25)], [0.79, Vector3(0.04, 0.02, 0.03), Vector3(0.1, 0.25, 0.2)], [0.88, Vector3(0.03, 0.05, 0.05), Vector3(0.2, 0.2, 0.2)], [1.0, Z, Z]],
		"left": [[0.0, &"grip"], [0.08, &"bolt", Vector3(0, -0.012, 0.0), &"over"], [0.16, &"bolt", Vector3(0, -0.012, 0.0), &"over"], [0.26, &"mag", Vector3(-0.03, 0.0, 0), &"side"], [0.31, &"mag", Vector3(-0.03, 0.0, 0), &"side"], [0.37, &"mag", Vector3(-0.2, -0.2, -0.05), &"side"], [0.45, &"belt"], [0.5, &"belt"],
				[0.59, &"mag", Vector3(-0.04, -0.12, 0), &"cup"], [0.64, &"mag", Vector3(0, 0.0, 0), &"cup"], [0.68, &"mag", Vector3(0, 0.0, 0), &"cup"], [0.75, &"gun", Vector3(-0.02, 0.15, -0.03), &"over"], [0.79, &"gun", Vector3(-0.01, 0.075, -0.03), &"over"], [0.94, &"grip"], [1.0, &"grip"]],
		"old": 0.37, "old_in_hand": 0.3, "fresh": [0.47, 0.64], "bolt": [0.09, 0.16, 0.2],
		"sounds": [[0.1, &"bolt_back"], [0.19, &"bolt_home"], [0.3, &"mag_out"], [0.64, &"mag_in"], [0.79, &"bolt_slap"]],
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
	# Worked from the hip of the gun: hand through the loop, down and back up.
	&"lever": {
		"gun": [[0.0, Z, Z], [0.3, Vector3(0, -0.005, 0.015), Vector3(0.16, 0.02, -0.12)], [0.5, Vector3(0, 0.0, 0.02), Vector3(0.2, 0.03, -0.16)], [0.75, Vector3(0, 0.008, -0.012), Vector3(0.02, 0.0, 0.03)], [1.0, Z, Z]],
		"left": [[0.0, &"grip"], [1.0, &"grip"]],
		"right": [[0.0, &"grip"], [0.45, &"grip", Vector3(0, -0.1, -0.07)], [0.55, &"grip", Vector3(0, -0.1, -0.07)], [0.85, &"grip"], [1.0, &"grip"]],
		"bolt": [0.12, 0.45, 0.56, 0.82], "casing": 0.4, "sounds": [[0.14, &"bolt_back"], [0.58, &"bolt_home"]],
	},
	# Broken open like an old shotgun, the empty pulled, a fat one pushed in, flicked shut.
	&"tube": {
		"gun": [[0.0, Z, Z], [0.14, Vector3(0.03, 0.05, 0.02), Vector3(0.25, 0.2, 0.25)], [0.24, Vector3(0.03, 0.0, 0.04), Vector3(-0.3, 0.25, 0.3)], [0.5, Vector3(0.03, 0.02, 0.04), Vector3(-0.25, 0.25, 0.3)], [0.62, Vector3(0.03, -0.02, 0.03), Vector3(-0.32, 0.25, 0.3)],
				[0.76, Vector3(0.03, 0.04, 0.02), Vector3(-0.1, 0.22, 0.25)], [0.84, Vector3(0.02, 0.1, -0.02), Vector3(0.35, 0.1, 0.1)], [0.9, Vector3(0.0, 0.02, 0.0), Vector3(0.05, 0.0, 0.0)], [1.0, Z, Z]],
		"left": [[0.0, &"grip"], [0.2, &"grip"], [0.3, &"port", Vector3(-0.02, 0.04, 0.05), &"pinch"], [0.36, &"port", Vector3(-0.06, 0.06, 0.14), &"pinch"], [0.46, &"belt"], [0.5, &"belt"], [0.6, &"port", Vector3(-0.02, 0.05, 0.1), &"pinch"], [0.66, &"port", Vector3(-0.01, 0.02, 0.02), &"pinch"], [0.8, &"grip"], [1.0, &"grip"]],
		"open": [0.16, 0.86], "fresh": [0.48, 0.66],
		"sounds": [[0.17, &"cylinder"], [0.64, &"shell_in"], [0.85, &"mag_slap"]],
	},
}


static func _at(keys: Array, u: float) -> int:
	var i := 0
	while i < keys.size() - 2 and u > keys[i + 1][0]:
		i += 1
	return i


static func _share(keys: Array, i: int, u: float) -> float:
	return smoothstep(0.0, 1.0, clampf((u - keys[i][0]) / maxf(keys[i + 1][0] - keys[i][0], 0.0001), 0.0, 1.0))


## [position, rotation] added to the held pose.
static func offset(clip: StringName, u: float) -> Array[Vector3]:
	var keys: Array = GUN[clip].gun
	var i := _at(keys, u)
	var t := _share(keys, i, u)
	return [(keys[i][1] as Vector3).lerp(keys[i + 1][1], t), (keys[i][2] as Vector3).lerp(keys[i + 1][2], t)]


## How far back the bolt, slide or pump is, 0..1.
static func bolt(clip: StringName, u: float) -> float:
	var t: Array = GUN[clip].get("bolt", [])
	if t.is_empty() or u <= t[0] or u >= t[-1]:
		return 0.0
	if u < t[1]:
		return smoothstep(t[0], t[1], u)
	var go: float = t[2] if t.size() > 3 else t[1]
	return 1.0 if u < go else 1.0 - (u - go) / (t[-1] - go)


## Where a hand is: [from key, to key, share]
static func hand(clip: StringName, side: String, u: float) -> Array:
	var keys: Array = GUN[clip].get(side, [])
	if keys.is_empty():
		return []
	var i := _at(keys, u)
	return [keys[i], keys[i + 1], _share(keys, i, u)]


## Something in the left hand: a magazine or a shell.
static func carries(clip: StringName, u: float) -> bool:
	var f: Array = GUN[clip].get("fresh", [])
	if f.is_empty():
		return false
	if f[0] is Array:
		return f.any(func(w: Array) -> bool: return u >= w[0] and u < w[1])
	return u >= f[0] and u < f[1]
