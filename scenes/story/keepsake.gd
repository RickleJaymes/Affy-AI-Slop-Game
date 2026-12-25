## The things people want back: small, a little shiny, made on the spot.
class_name Keepsake

const GOLD := Color(0.8, 0.55, 0.16)


static func make(id: StringName) -> MeshInstance3D:
	var k := MeshKit.new()
	match id:
		&"moist":                      # a memory card in its case
			k.block(Vector3(0.12, 0.022, 0.16), MeshKit.place(Vector3(0, 0.011, 0)), Color(0.1, 0.1, 0.12), 0.2, 0.4, 0.004)
			k.block(Vector3(0.07, 0.012, 0.09), MeshKit.place(Vector3(0, 0.028, 0.01)), Color(0.75, 0.35, 0.08), 0.0, 0.5, 0.003)
		&"bunny":                      # a camera with its bracket
			k.block(Vector3(0.12, 0.12, 0.26), MeshKit.place(Vector3(0, 0.1, 0)), Color(0.1, 0.1, 0.11), 0.3, 0.4, 0.015)
			k.rod(Vector3(0, 0.1, -0.13), Vector3(0, 0.1, -0.16), 0.045, Color(0.02, 0.02, 0.03), 0.6, 0.12, 14)
			k.block(Vector3(0.22, 0.01, 0.18), MeshKit.place(Vector3(0, 0.19, 0.0), Vector3(0.2, 0, 0)), Color(0.04, 0.05, 0.12), 0.4, 0.2, 0.002)
			k.rod(Vector3(0, 0.0, 0.05), Vector3(0, 0.06, 0.05), 0.02, Color(0.5, 0.5, 0.5), 0.8, 0.4, 8)
		&"tdog":                       # a red tin
			k.rod(Vector3.ZERO, Vector3(0, 0.15, 0), 0.06, Color(0.55, 0.05, 0.03), 0.4, 0.4, 16)
			k.rod(Vector3(0, 0.15, 0), Vector3(0, 0.175, 0), 0.063, GOLD, 0.8, 0.35, 16)
			k.block(Vector3(0.07, 0.07, 0.006), MeshKit.place(Vector3(0, 0.08, 0.059)), Color(0.8, 0.72, 0.5), 0.0, 0.8, 0.002)
		&"affy":                       # STOP
			var lean := Vector3(0.25, 0, 0)
			for i in 4:                # an octagon out of four crossed bars
				k.block(Vector3(0.62, 0.257, 0.014), MeshKit.place(Vector3(0, 0.36, 0), lean + Vector3(0, 0, i * PI * 0.25)), Color(0.5, 0.03, 0.02), 0.2, 0.5, 0.002)
			k.block(Vector3(0.4, 0.09, 0.006), MeshKit.place(Vector3(0, 0.362, 0.01), lean), Color(0.85, 0.83, 0.78), 0.0, 0.6, 0.002)
		&"rick":                       # alligator shoes, in purple of course
			for s: float in [-0.065, 0.065]:
				k.block(Vector3(0.09, 0.05, 0.27), MeshKit.place(Vector3(s, 0.035, 0), Vector3(0, s * 1.5, 0)), Color(0.2, 0.05, 0.33), 0.1, 0.18, 0.02)
				k.rod(Vector3(s, 0.05, 0.08), Vector3(s, 0.12, 0.085), 0.042, Color(0.17, 0.04, 0.28), 0.1, 0.2, 12)
				k.block(Vector3(0.05, 0.012, 0.03), MeshKit.place(Vector3(s, 0.066, -0.01)), GOLD, 0.9, 0.25, 0.004)
		&"old_man":                    # the ring
			for i in 18:
				var a := TAU * i / 18.0
				var b := TAU * (i + 1) / 18.0
				k.rod(Vector3(cos(a) * 0.075, 0.09 + sin(a) * 0.075, 0), Vector3(cos(b) * 0.075, 0.09 + sin(b) * 0.075, 0), 0.012, GOLD, 0.95, 0.2, 8)
			k.block(Vector3.ONE * 0.035, MeshKit.place(Vector3(0, 0.185, 0), Vector3(0.6, 0.8, 0.3)), Color(0.75, 0.9, 0.95), 0.1, 0.06, 0.004)
			k.block(Vector3(0.14, 0.02, 0.1), MeshKit.place(Vector3(0, 0.01, 0)), Color(0.35, 0.04, 0.08), 0.0, 0.9, 0.006)
		&"lapper":                     # a hard drive, unplugged
			k.block(Vector3(0.2, 0.045, 0.28), MeshKit.place(Vector3(0, 0.023, 0)), Color(0.22, 0.23, 0.25), 0.7, 0.35, 0.006)
			k.block(Vector3(0.15, 0.004, 0.14), MeshKit.place(Vector3(0, 0.047, -0.03)), Color(0.82, 0.8, 0.72), 0.0, 0.7, 0.001)
			k.block(Vector3(0.12, 0.003, 0.03), MeshKit.place(Vector3(0, 0.05, -0.07)), Color(0.6, 0.06, 0.04), 0.0, 0.7, 0.001)
			k.block(Vector3(0.12, 0.02, 0.02), MeshKit.place(Vector3(0.01, 0.02, 0.145)), Color(0.03, 0.03, 0.03), 0.0, 0.7, 0.003)
			for i in 5:                # its cable, going nowhere
				k.rod(Vector3(0.03 + i * 0.03, 0.02, 0.15 + 0.03 * sin(i * 1.7)), Vector3(0.06 + i * 0.03, 0.012, 0.15 + 0.03 * sin((i + 1) * 1.7)), 0.008, Color(0.03, 0.03, 0.03), 0.0, 0.7, 6)
			k.rod(Vector3(0.05, 0.047, 0.09), Vector3(0.05, 0.0495, 0.09), 0.008, Color(0.1, 0.7, 0.45), 0.0, 0.3, 8)
		_:                             # a photograph
			k.block(Vector3(0.2, 0.006, 0.24), MeshKit.place(Vector3(0, 0.01, 0), Vector3(0.05, 0.3, 0)), Color(0.82, 0.8, 0.74), 0.0, 0.5, 0.001)
			k.block(Vector3(0.16, 0.004, 0.16), MeshKit.place(Vector3(0.006, 0.0135, -0.02), Vector3(0.05, 0.3, 0)), Color(0.05, 0.06, 0.08), 0.0, 0.2, 0.001)
	var holder := Node3D.new()
	var made := k.instance(holder, Vector3.ZERO, 40.0)
	holder.remove_child(made)
	holder.free()
	return made
