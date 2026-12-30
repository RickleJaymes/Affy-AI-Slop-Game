## What is alive and wants nothing: deer, crows, rats.
class_name Critters

static func deer() -> ArrayMesh:
	var s := Shape.new(5)
	s.shade = 0.09
	var coat := Color(0.66, 0.38, 0.18)
	var dark := Color(0.3, 0.17, 0.1)
	s.at = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 1.02, 0))          # along z, head towards -Z
	s.loft([[Vector3(0, -0.72, 0.1), 0.1, 0.12, coat], [Vector3(0, -0.5, 0.04), 0.19, 0.22, coat], [Vector3(0, -0.1, 0.0), 0.17, 0.22, coat], [Vector3(0, 0.4, 0.02), 0.19, 0.21, coat], [Vector3(0, 0.62, 0.02), 0.1, 0.12, coat.lightened(0.2)]], 8)
	s.at = Transform3D.IDENTITY
	s.loft([[Vector3(0, 0.98, -0.6), 0.13, 0.17, coat], [Vector3(0, 1.3, -0.82), 0.085, 0.12, coat], [Vector3(0, 1.52, -0.9), 0.075, 0.095, coat]], 7)
	s.at = Transform3D(Basis(Vector3.RIGHT, -PI / 2 - 0.35), Vector3(0, 1.58, -0.86))
	s.loft([[Vector3(0, -0.06, 0), 0.08, 0.095, coat], [Vector3(0, 0.12, 0), 0.07, 0.08, coat], [Vector3(0, 0.3, -0.01), 0.038, 0.045, dark], [Vector3(0, 0.35, -0.01), 0.025, 0.03, Color(0.1, 0.07, 0.06)]], 7)
	s.at = Transform3D.IDENTITY
	for x: float in [-1.0, 1.0]:
		s.blade(Vector3(0.06 * x, 1.64, -0.84), Vector3(0.2 * x, 1.76, -0.78), Vector3(0.02, 0.05, 0.02), coat.darkened(0.2))
		s.box(Vector3(0.07 * x, 1.6, -0.97), Vector3(0.015, 0.03, 0.03), Color(0.06, 0.04, 0.03))
		var horn := Color(0.62, 0.54, 0.46)
		var p: Array[Vector3] = [Vector3(0.045 * x, 1.66, -0.86), Vector3(0.16 * x, 1.88, -0.8), Vector3(0.27 * x, 2.08, -0.82), Vector3(0.22 * x, 2.3, -0.94)]
		for i in 3:
			s.rod(p[i], p[i + 1], 0.018 - i * 0.004, horn, 4)
			s.rod(p[i].lerp(p[i + 1], 0.7), p[i].lerp(p[i + 1], 0.7) + Vector3(0.02 * x, 0.15, -0.12), 0.01, horn, 4)
		for z: float in [-0.48, 0.55]:
			s.loft([[Vector3(0.11 * x, 0, z), 0.032, 0.04, dark], [Vector3(0.11 * x, 0.08, z), 0.026, 0.03, coat.darkened(0.15)], [Vector3(0.115 * x, 0.5, z + 0.03 * signf(z)), 0.035, 0.045, coat], [Vector3(0.12 * x, 1.0, z), 0.08, 0.12, coat]], 6)
	return s.commit(true)


static func crow() -> ArrayMesh:       ## wings are moved by the tint-free shader of nobody: two poses are enough, see Birds
	var s := Shape.new(6)
	var black := Color(0.09, 0.09, 0.12)
	s.at = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.12, 0))
	s.loft([[Vector3(0, -0.2, 0), 0.02, 0.01, black], [Vector3(0, -0.08, 0), 0.05, 0.05, black], [Vector3(0, 0.08, 0), 0.055, 0.06, black], [Vector3(0, 0.17, 0.02), 0.04, 0.04, black], [Vector3(0, 0.22, 0.02), 0.012, 0.012, Color(0.25, 0.22, 0.2)], [Vector3(0, 0.28, 0.015), 0.003, 0.003, Color(0.25, 0.22, 0.2)]], 6)
	s.at = Transform3D.IDENTITY
	for x: float in [-1.0, 1.0]:
		s.rod(Vector3(0.02 * x, 0, 0), Vector3(0.02 * x, 0.08, 0), 0.006, Color(0.2, 0.17, 0.15), 3)
	return s.commit(true)


static func wing() -> ArrayMesh:       ## the right one, from the shoulder outwards
	var s := Shape.new(7)
	var black := Color(0.11, 0.11, 0.14)
	s.tri(Vector3(0, 0, -0.07), Vector3(0.22, 0, -0.1), Vector3(0, 0, 0.09), black)
	s.tri(Vector3(0.22, 0, -0.1), Vector3(0.42, 0, 0.05), Vector3(0, 0, 0.09), black.lightened(0.05))
	return s.commit(true)


static func rat() -> ArrayMesh:
	var s := Shape.new(8)
	var fur := Color(0.27, 0.23, 0.21)
	s.at = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.05, 0))
	s.loft([[Vector3(0, -0.12, 0), 0.02, 0.02, fur], [Vector3(0, -0.05, 0), 0.05, 0.045, fur], [Vector3(0, 0.05, 0), 0.04, 0.04, fur], [Vector3(0, 0.15, 0), 0.008, 0.008, Color(0.6, 0.4, 0.38)]], 6)
	s.at = Transform3D.IDENTITY
	s.rod(Vector3(0, 0.04, 0.11), Vector3(0.03, 0.02, 0.3), 0.006, Color(0.55, 0.38, 0.36), 3)
	return s.commit()
