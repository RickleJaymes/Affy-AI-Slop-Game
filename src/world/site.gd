## What every hand-made zone is put together with: walls and roofs of houses, floors, bodies, pages, and the traces of whoever died last.
class_name Site
extends Node3D

var maze: Maze
var plan: MazePlan
var door: Node3D                       ## of the one safe house
var door_mid := Vector3(0.97, 0, 0)    ## from its hinge
var door_at: Vector3                   ## in front of it
var page_things: Array[Thing] = []
var fall_thing: Thing


func build(m: Maze) -> void:
	maze = m
	plan = m.plan
	stand()


## Everything that stands there.
func stand() -> void:
	pass

# --- Tools ------------------------------------------------------------------------------------------------------------------------------

func _mesh(s: Shape, into: Node = self, leaves := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = s.commit(leaves)
	into.add_child(m)
	return m


func _put(name: String, k: int, at: Vector3, yaw := 0.0, block := 0.0, scale_ := 1.0, solid := true) -> MeshInstance3D:
	var p := Build.prop(self, name, k, at, yaw, scale_, solid and block > 0.0)
	if block > 0.0:
		plan.block(at, block)
	if p.mesh.get_aabb().size.y * scale_ < 3.0:                               # walls hide it from further away anyway
		p.visibility_range_end = 48.0
	return p


## A wall of a house along squares from `a` to `b` (both included), with ways through at `gaps`. Boards outside, plaster inside.
func _wall(s: Shape, o: Vector3, a: Vector2i, b: Vector2i, tall: float, gaps: Array, outer: Color, inner: Color, windows: Array = []) -> void:
	var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
	var along_x := step.x != 0
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y)) + 1
	var from := -1
	for i in n + 1:
		var q := a + step * i
		var gap := i == n or q in gaps
		if gap:
			if from >= 0:                                        # one body for each unbroken piece
				var p := o + Vector3(a.x + step.x * (from + i - 1) * 0.5 + 0.5, tall * 0.5, a.y + step.y * (from + i - 1) * 0.5 + 0.5)
				var long := float(i - from)
				Build.solid(self, Vector3(long, tall, 0.34) if along_x else Vector3(0.34, tall, long), Transform3D(Basis.IDENTITY, p))
				from = -1
			if i < n:                                             # over the door
				var c := o + Vector3(q.x + 0.5, (tall + 2.35) * 0.5, q.y + 0.5)
				s.box(c, Vector3(1, tall - 2.35, 0.3) if along_x else Vector3(0.3, tall - 2.35, 1), outer.darkened(0.1))
			continue
		if from < 0:
			from = i
		plan.wall_off(plan.tile(o + Vector3(q.x + 0.5, 0, q.y + 0.5)))
		var mid := o + Vector3(q.x + 0.5, 0, q.y + 0.5)
		var window := q in windows
		for piece: Array in [[0.0, 0.95], [2.05, tall]] if window else [[0.0, tall]]:
			var y: float = (piece[0] + piece[1]) * 0.5
			var h: float = piece[1] - piece[0]
			for k in 2:                                            # two boards a metre, uneven
				var off := (k - 0.5) * 0.5
				var tone := outer.darkened(s.rand(0.0, 0.2))
				var at := mid + (Vector3(off, y, 0) if along_x else Vector3(0, y, off))
				s.box(at, Vector3(0.49, h, 0.24 + s.rand(0, 0.05)) if along_x else Vector3(0.24 + s.rand(0, 0.05), h, 0.49), tone)
			for side: float in [-1.0, 1.0]:                        # inside it's another colour
				var inside := plan.indoors.has(plan.tile(mid + (Vector3(0, 0, side) if along_x else Vector3(side, 0, 0))))
				if inside:
					var at := mid + Vector3(0, y, 0) + (Vector3(0, 0, 0.16 * side) if along_x else Vector3(0.16 * side, 0, 0))
					s.box(at, Vector3(1.0, h, 0.03) if along_x else Vector3(0.03, h, 1.0), inner.darkened(s.rand(0.0, 0.05)))
		if window:
			s.glow = 0.12
			s.box(mid + Vector3(0, 1.5, 0), Vector3(1, 1.1, 0.04) if along_x else Vector3(0.04, 1.1, 1), Color(0.75, 0.62, 0.36))
			s.glow = 0.0
			for t: float in [-0.35, 0.28]:                          # nailed up
				s.box(mid + Vector3(0, 1.5 + t, 0), Vector3(1.15, 0.2, 0.36) if along_x else Vector3(0.36, 0.2, 1.15), Props.WOOD.darkened(s.rand(0, 0.2)), Vector2.ONE, Vector3(0, 0, s.rand(-0.14, 0.14)) if along_x else Vector3(s.rand(-0.14, 0.14), 0, 0))


func _inside(name: String, o: Vector3, r: Rect2i, is_safe := false) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var t := plan.tile(o + Vector3(x + 0.5, 0, y + 0.5))
			plan.indoors[t] = name
			if is_safe:
				plan.safe[t] = true


func _planks(s: Shape, o: Vector3, r: Rect2i, tone: Color, y := 0.07) -> void:
	for x in range(r.position.x, r.end.x):
		s.box(o + Vector3(x + 0.5, y - 0.1, r.position.y + r.size.y * 0.5), Vector3(0.97, 0.2, r.size.y), tone.darkened(s.rand(0.0, 0.18)))


## Two slopes over squares `r`, the ridge along x, and a flat ceiling that stops the camera.
func _roof(s: Shape, o: Vector3, r: Rect2, eaves: float, ridge: float, tone: Color, ceiling: float) -> void:
	var over := 0.7
	var x0 := r.position.x - over
	var x1 := r.end.x + over
	var z0 := r.position.y - over
	var z1 := r.end.y + over
	var zm := (z0 + z1) * 0.5
	var n := int((x1 - x0) / 0.9)
	for i in n:
		var a := lerpf(x0, x1, float(i) / n)
		var b := lerpf(x0, x1, float(i + 1) / n) - 0.03
		for side in 2:
			var z := z0 if side == 0 else z1
			var long := Vector2(zm - z, ridge - eaves).length()
			var c := o + Vector3((a + b) * 0.5, (eaves + ridge) * 0.5, (z + zm) * 0.5)
			s.box(c, Vector3(b - a, 0.09, long), tone.darkened(s.rand(0.0, 0.2)), Vector2.ONE, Vector3(-atan2(ridge - eaves, zm - z) if side == 0 else atan2(ridge - eaves, z - zm), 0, 0))
	for x: float in [r.position.x + 0.5, r.end.x - 0.5]:                # gables
		var g := [Vector3(x, eaves - 0.4, r.position.y), Vector3(x, eaves - 0.4, r.end.y), Vector3(x, ridge - 0.25, zm)]
		s.tri(o + g[0], o + g[1], o + g[2], tone.lerp(Color(0.7, 0.66, 0.58), 0.6))
		s.tri(o + g[1], o + g[0], o + g[2], tone.darkened(0.3))
	Build.solid(self, Vector3(r.size.x, 0.4, r.size.y), Transform3D(Basis.IDENTITY, o + Vector3(r.position.x + r.size.x * 0.5, ceiling + 0.2, r.position.y + r.size.y * 0.5)))


## Somebody who won't get up again. The ones asleep look just like this.
func _body(kind: StringName, look: int, at: Vector3, yaw: float) -> void:
	var b := Body.new()
	add_child(b)
	b.setup(People.dead(kind, look), true, 0.3 if look % 2 else 0.7)
	b.fall = 1.0
	b.position = at
	b.rotation.y = yaw
	if b.is_inside_tree():
		b.animate(0.0)
	else:
		b.ready.connect(func() -> void: b.animate(0.0))
	b.mesh.visibility_range_end = 40.0


## Pages on the ground, and what whoever died here last left behind.
func _papers() -> void:
	for i in plan.pages.size():
		var p := plan.pages[i]
		var t := Thing.make(self, p.at + Vector3(0, 0.05, 0), "Pick up the page", "page", [i], 0.0, 1.9)
		t.mark = 0.25
		t.model(Props.get_mesh("page", i % 3), Transform3D(Basis(Vector3.UP, p.yaw).scaled(Vector3.ONE * 1.25), Vector3.ZERO))
		page_things.append(t)
	fall_thing = Thing.make(self, plan.fall.at, "Look at what's left here", "fall", [], 0.4, 2.2)
	fall_thing.mark = 0.4
	fall_thing.model(Props.get_mesh("bag"), Transform3D(Basis(Vector3.UP, 0.6), Vector3(0.3, 0, 0.2)))
	fall_thing.model(Props.get_mesh("bedroll", 1), Transform3D(Basis(Vector3.UP, plan.fall.yaw), Vector3(-0.3, 0.02, 0)))
	fall_thing.visible = false
	fall_thing.enabled = false
