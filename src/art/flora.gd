## Plants. Leaves use the two-sided material, trunks are leaves as well (one mesh, one draw).
class_name Flora

static func pine(p_seed: int, autumn := false, low := 1.7) -> ArrayMesh:
	var s := Shape.new(p_seed)
	s.shade = 0.1
	var tall := s.rand(9.0, 13.5)
	var bark := Color(0.2, 0.14, 0.1)
	s.sway = 0.09
	s.sway_from = 1.5
	s.loft([[Vector3.ZERO, 0.3, 0.3, bark], [Vector3(0, tall * 0.5, 0), 0.19, 0.19, bark], [Vector3(0, tall * 0.98, 0), 0.02, 0.02, bark]], 6)
	var tones: Array = [Color(0.17, 0.27, 0.13), Color(0.13, 0.24, 0.15), Color(0.22, 0.31, 0.13)]
	if autumn:
		tones = [Color(0.62, 0.43, 0.12), Color(0.54, 0.36, 0.1), Color(0.44, 0.38, 0.14)]
	var layers := 14
	for k in layers:
		var h := float(k) / (layers - 1)
		var y := lerpf(low, tall * 0.96, pow(h, 0.92))
		var reach := lerpf(3.0, 0.5, pow(h, 0.9)) * s.rand(0.88, 1.1)
		var count := 10 - int(h * 4)
		var turn := s.rand(0, TAU)
		for i in count:
			var a := turn + TAU * i / count + s.rand(-0.15, 0.15)
			var way := Vector3(cos(a), 0, sin(a))
			var across := Vector3(-way.z, 0, way.x)
			var long := reach * s.rand(0.8, 1.12)
			var tone: Color = s.pick(tones).darkened(0.3 * (1.0 - h))
			var from := Vector3(0, y, 0)
			var mid := from + way * long * 0.5 + Vector3(0, -long * 0.1, 0)
			var tip := from + way * long + Vector3(0, -long * 0.42, 0)
			var wide := across * long * 0.17
			s.tri(from, mid - wide, mid + wide, tone)
			s.tri(mid - wide, tip, mid + wide, tone.lightened(0.07))
			for j: float in [-1.0, 1.0]:                # fingers hanging off the sides
				var root := from.lerp(mid, 0.55) + across * j * long * 0.05
				var end := root + (way * 0.75 + across * j * 0.55) * long * 0.52 + Vector3(0, -long * 0.24, 0)
				s.blade(root, end, (across - way * j * 0.6).normalized() * long * 0.09, tone.darkened(0.08), 0.45)
				var root2 := from.lerp(mid, 1.1)
				s.blade(root2, root2 + (way * 0.8 + across * j * 0.5) * long * 0.38 + Vector3(0, -long * 0.22, 0), (across - way * j * 0.6).normalized() * long * 0.07, tone.lightened(0.04), 0.4)
	return s.commit(true)


static func grass(p_seed: int, tones: Array, tall := 0.55, blades := 9) -> ArrayMesh:
	var s := Shape.new(p_seed)
	s.shade = 0.13
	s.sway = 0.7
	for i in blades:
		var a := s.rand(0, TAU)
		var at := Vector3(cos(a), 0, sin(a)) * s.rand(0.0, 0.2)
		var out := Vector3(cos(a + s.rand(-0.6, 0.6)), 0, sin(a)) * s.rand(0.1, 0.42) * tall * 1.4
		var h := tall * s.rand(0.55, 1.15)
		var wide := Vector3(-sin(a), 0, cos(a)) * s.rand(0.028, 0.05) * (0.6 + tall)
		var tone: Color = s.pick(tones)
		var mid := at + out * 0.35 + Vector3(0, h * 0.6, 0)
		s.tri(at - wide * 0.7, mid - wide, mid + wide, tone.darkened(0.25))
		s.tri(at - wide * 0.7, mid + wide, at + wide * 0.7, tone.darkened(0.25))
		s.tri(mid - wide, at + out + Vector3(0, h, 0), mid + wide, tone)
	return s.commit(true)


static func corn(p_seed: int) -> ArrayMesh:
	var s := Shape.new(p_seed)
	s.shade = 0.12
	s.sway = 0.3
	for i in 4:
		var at := Vector3(s.rand(-0.4, 0.4), 0, s.rand(-0.4, 0.4))
		var tall := s.rand(2.0, 2.7)
		var tone: Color = s.pick([Color(0.5, 0.47, 0.2), Color(0.42, 0.44, 0.19), Color(0.6, 0.5, 0.24)])
		s.loft([[at, 0.03, 0.03, tone.darkened(0.2)], [at + Vector3(0, tall, 0), 0.012, 0.012, tone]], 4)
		for k in 7:
			var a := k * 2.4 + i
			var way := Vector3(cos(a), 0, sin(a))
			var y := tall * (0.18 + 0.11 * k)
			var from := at + Vector3(0, y, 0)
			var mid := from + way * 0.32 + Vector3(0, 0.22, 0)
			var wide := Vector3(-way.z, 0, way.x) * 0.045
			s.tri(from, mid - wide, mid + wide, tone)
			s.tri(mid - wide, mid + way * 0.36 + Vector3(0, -0.3, 0), mid + wide, tone.lightened(0.08))
		if i < 2:
			s.loft([[at + Vector3(0.05, tall * 0.5, 0), 0.03, 0.03, Color(0.85, 0.7, 0.25)], [at + Vector3(0.09, tall * 0.5 + 0.12, 0), 0.045, 0.045, Color(0.85, 0.68, 0.22)], [at + Vector3(0.13, tall * 0.5 + 0.26, 0), 0.01, 0.01, tone]], 5)
		s.blade(at + Vector3(0, tall, 0), at + Vector3(0.08, tall + 0.35, 0.05), Vector3(0.05, 0, 0), Color(0.66, 0.52, 0.28))
	return s.commit(true)


static func bush(p_seed: int, tones: Array, size := 1.0) -> ArrayMesh:
	var s := Shape.new(p_seed)
	s.shade = 0.12
	s.sway = 0.2
	for i in 44:
		var a := s.rand(0, TAU)
		var up := s.rand(0.05, 1.0)
		var way := Vector3(cos(a) * sqrt(1.0 - up * up * 0.8), up, sin(a) * sqrt(1.0 - up * up * 0.8))
		var tip := way * size * s.rand(0.75, 1.1)
		var wide := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized() * size * s.rand(0.1, 0.17)
		s.blade(way * size * 0.2, tip, wide, s.pick(tones), 0.6)
	return s.commit(true)


static func ivy(p_seed: int, tones: Array) -> ArrayMesh:      ## hangs in front of a wall that faces +Z, from y = 0 down
	var s := Shape.new(p_seed)
	s.shade = 0.14
	for i in 9:
		var x := s.rand(-1.0, 1.0)
		var y := 0.0
		var long := s.rand(0.8, 3.4)
		while y < long:
			var way := Vector3(s.rand(-0.7, 0.7), -1, s.rand(0.05, 0.35)).normalized()
			var from := Vector3(x + s.rand(-0.12, 0.12), -y, 0.03)
			s.blade(from, from + way * 0.34, Vector3(0.11, 0, 0.02), s.pick(tones), 0.5)
			y += 0.17
	return s.commit(true)


static func dead_tree(p_seed: int) -> ArrayMesh:
	var s := Shape.new(p_seed)
	var bark := Color(0.27, 0.22, 0.18)
	var tops: Array = [[Vector3.ZERO, Vector3(0.1, 2.4, 0.05), 0.22]]
	s.loft([[Vector3.ZERO, 0.3, 0.28, bark], [Vector3(0.1, 2.4, 0.05), 0.18, 0.17, bark]], 6)
	for level in 3:
		var next: Array = []
		for t: Array in tops:
			for i in 2 + int(level == 0):
				var a := s.rand(0, TAU)
				var to: Vector3 = t[1] + Vector3(cos(a) * 1.1, s.rand(0.7, 1.6), sin(a) * 1.1) * (1.0 - level * 0.22)
				s.rod(t[1], to, t[2] * 0.5, bark.darkened(level * 0.06), 4)
				next.append([t[1], to, t[2] * 0.55])
		tops = next
	return s.commit()


static func mountain(p_seed: int, snow: bool, tone: Color) -> ArrayMesh:
	var s := Shape.new(p_seed)
	s.shade = 0.07
	var white := Color(0.88, 0.92, 0.97)
	var rings := []
	for r: Array in [[0.0, 1.0], [0.3, 0.76], [0.55, 0.5], [0.74, 0.3], [0.9, 0.13], [1.0, 0.03]]:
		rings.append([Vector3(s.rand(-0.04, 0.04), r[0], s.rand(-0.04, 0.04)), r[1], r[1], white if snow and r[0] > 0.5 else white.lerp(tone, 0.55) if snow and r[0] > 0.25 else tone.lightened(r[0] * 0.12)])
	s.loft(rings, 11, false, true, s.rand(0, TAU), 0.17)
	return s.commit()
