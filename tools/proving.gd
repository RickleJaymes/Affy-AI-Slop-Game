## A plain place to try things in: one big yard, a house with a flat roof, a wall to climb over, a ledge, a drop.
extends Level

func make() -> void:
	dark = true
	bounds = AABB(Vector3(-32, -6, -92), Vector3(64, 20, 124))
	Looks.light(self, Looks.ALL[2])
	start = Vector3(-2, 0.05, 24)
	start_row = Vector3(0, 0, 1.2)
	route = PackedVector3Array([Vector3(0, 0, 26), Vector3(0, 0, -20), Vector3(0, 0, -86)])
	leave_at = 9.0
	section("floor", true)
	ground(-30, -90, 30, 30, 0.0, [Color(0.3, 0.31, 0.32), Color(0.33, 0.33, 0.33), Color(0.28, 0.29, 0.31)])
	section("walls")
	var c := Color(0.5, 0.42, 0.36)
	wall(Vector3(-30, 0, 30), Vector3(-30, 0, -90), 6, c, c)
	wall(Vector3(30, 0, -90), Vector3(30, 0, 30), 6, c, c)
	wall(Vector3(30, 0, 30), Vector3(-30, 0, 30), 6, c, c)
	wall(Vector3(-30, 0, -90), Vector3(30, 0, -90), 6, c, c)
	# A wall across with two ways through it, and one only the dead take.
	wall(Vector3(-30, 0, -20), Vector3(30, 0, -20), 3, c, c, [[10, 13, 0, 2.4, Color.WHITE], [40, 44, 0, 2.6, Color.WHITE]])
	over(Vector3(0, 0, -21.2), Vector3(0, 0, -18.8))
	opening(Vector3(-20, 0, -20), Vector3(-17, 0, -20))
	box(Vector3(6, 0.5, -8), Vector3(8, 1.0, 1.0), c, Build.THINGS)
	vault(Vector3(6, 0, -6.9), Vector3(6, 0, -9.1))
	slab(-28, -60, -12, -46, 3.2, c)
	stairs(Vector3(-5, 0, -50), Vector3(-12, 3.2, -50), 2.0, c)
	drop_link(Vector3(-20, 3.2, -46.6), Vector3(-20, 0, -44.5))
	for p: Vector3 in [Vector3(-24, 0, -30), Vector3(24, 0, -30), Vector3(-24, 0, 12), Vector3(24, 0, 14), Vector3(0, 0, -40), Vector3(20, 0, -56), Vector3(-24, 0, -70), Vector3(0, 0, -80), Vector3(24, 0, -82), Vector3(-8, 0, 27), Vector3(10, 0, 27)]:
		lair(p)
	for p: Vector3 in [Vector3(-10, 0, -32), Vector3(12, 0, -42), Vector3(0, 0, -62)]:
		roam(p, 6.0, 6)
	for i in 12:
		find(Vector3(-20 + i * 3.4, 0.02, -10 - i * 6), 0.3 * i, [["medical"], ["gadget"], ["ammo"], ["gun"]][i % 4], i % 3 == 0)
	boss(Vector3(10, 0, -66), 0.0)
	closet(Vector3(28, 0, -28), PI / 2)
	closet(Vector3(28, 0, -70), PI / 2)
	scrap(Vector3(3, 0, 10), 20)
	mounted_gun(Vector3(14, 0, 4), 0.0)


func tick(_d: float) -> void:
	if Net.guest or world.over:
		return
	var ok := true
	var n := 0
	for p: Survivor in world.people.values():
		if p.in_play():
			n += 1
			ok = ok and p.at.z < -82.0
	if ok and n > 0:
		world.finish(true)
