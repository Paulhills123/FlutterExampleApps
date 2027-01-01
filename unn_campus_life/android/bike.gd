class_name Bike extends RefCounted
# The bicycle: its shape, where some stand on campus, and the rider's legs. Drawn from tubes here, no real maker's design. x forward, y up, wheels .33 m.
const INFO := {type = "bike", long = 1.72, wide = .5, top = 9.5, pull = 2.6, base = 1.04, high = 1.12, eye = [.12, 0., 1.72], seat = [-.2, 0., .96], open = true, wheels = [[.52, .33, 0.], [-.52, .33, 0.]]}
const HUB := Vector3(-.04, .3, 0); const ARM := .17
const AT := {paint = 0, rubber = 1, steel = 2, seat = 3, lamp = 4, red = 5} # squares in the two small pictures
class Tubes:
	var s := SurfaceTool.new()
	func _init(): s.begin(Mesh.PRIMITIVE_TRIANGLES)
	func ring(c0: Vector3, c1: Vector3, x: Vector3, z: Vector3, r0: float, r1: float, N: int, col: int):
		s.set_uv(Vector2((col + .5) / 8., .5))
		for j in N:
			var a := TAU * j / N; var b := TAU * (j + 1) / N; var p := x * cos(a) + z * sin(a); var q := x * cos(b) + z * sin(b)
			for e in [[c0 + p * r0, p], [c1 + p * r1, p], [c1 + q * r1, q], [c0 + p * r0, p], [c1 + q * r1, q], [c0 + q * r0, q]]: s.set_normal(e[1]); s.add_vertex(e[0])
	func tube(a: Vector3, b: Vector3, r: float, col := 0, N := 7, r2 := -1.):
		var d := (b - a).normalized(); var x := d.cross(Vector3.UP if absf(d.y) < .9 else Vector3.RIGHT).normalized(); ring(a, b, x, d.cross(x), r, r if r2 < 0. else r2, N, col)
	func tyre(c: Vector3, R: float, r: float, col: int, N := 22):
		for j in N:
			var a := TAU * j / N; var b := TAU * (j + 1) / N; tube(c + Vector3(cos(a), sin(a), 0) * R, c + Vector3(cos(b), sin(b), 0) * R, r, col, 6)
	func done() -> ArrayMesh: return s.commit()

static func wheel(t: Tubes, c: Vector3):
	t.tyre(c, .31, .02, AT.rubber); t.tyre(c, .285, .01, AT.steel, 18); t.tube(c - Vector3(0, 0, .04), c + Vector3(0, 0, .04), .02, AT.steel)
	for i in 14: var a := TAU * i / 14.; t.tube(c + Vector3(0, 0, .025 if i % 2 else -.025), c + Vector3(cos(a), sin(a), 0) * .28, .0022, AT.steel, 3)
static func frame(t: Tubes):
	var head := Vector3(.33, .84, 0); var low := Vector3(.37, .66, 0); var top := Vector3(-.17, .8, 0); var back := Vector3(-.52, .33, 0)
	t.tube(head, top, .017); t.tube(low, HUB, .021); t.tube(HUB, top, .017); t.tube(head + Vector3(-.01, .03, 0), low + Vector3(.01, -.02, 0), .024)
	for z in [-.05, .05]: t.tube(top, back + Vector3(0, 0, z), .009); t.tube(HUB, back + Vector3(0, 0, z), .011); t.tube(Vector3(-.2, .73, z * 1.2), Vector3(-.76, .73, z * 1.2), .006, AT.rubber); t.tube(back + Vector3(0, 0, z * 1.4), Vector3(-.74, .73, z * 1.3), .006, AT.rubber)
	for i in 5: t.tube(Vector3(-.4 - i * .08, .735, -.07), Vector3(-.4 - i * .08, .735, .07), .006, AT.rubber) # the carrier
	t.tube(top, Vector3(-.2, .92, 0), .012, AT.steel); t.tube(Vector3(-.36, .945, 0), Vector3(-.2, .945, 0), .075, AT.seat, 9, .055); t.tube(Vector3(-.2, .945, 0), Vector3(-.04, .94, 0), .055, AT.seat, 9, .018); t.tube(Vector3(-.365, .945, 0), Vector3(-.36, .945, 0), .02, AT.seat, 9, .075)
	t.tube(Vector3(-.78, .7, 0), Vector3(-.75, .7, 0), .028, AT.red); t.tube(Vector3(-.783, .7, 0), Vector3(-.78, .7, 0), .002, AT.red, 7, .028)
	for q in [[1.15, 2.95]]: var last := Vector3.ZERO; for i in 9: var a: float = lerpf(q[0], q[1], i / 8.); var p := Vector3(-.52 + cos(a) * .36, .33 + sin(a) * .36, 0); if i: t.tube(last, p, .022, AT.paint, 5); last = p # the mudguard
	t.tube(HUB + Vector3(-.02, 0, .035), back + Vector3(0, 0, .035), .02, AT.rubber, 5) # chain
	t.tube(Vector3(-.12, .3, .06), Vector3(-.2, .02, .16), .008, AT.steel) # the stand
static func fork(t: Tubes): # measured from the front axle
	for z in [-.045, .045]: t.tube(Vector3(0, 0, z), Vector3(-.13, .36, z), .011)
	t.tube(Vector3(-.13, .35, -.05), Vector3(-.13, .35, .05), .013); t.tube(Vector3(-.13, .36, 0), Vector3(-.22, .66, 0), .014, AT.steel); t.tube(Vector3(-.22, .66, 0), Vector3(-.16, .7, 0), .013, AT.steel)
	t.tube(Vector3(-.16, .7, -.12), Vector3(-.16, .7, .12), .011, AT.steel)
	for z in [-1., 1.]: t.tube(Vector3(-.16, .7, .12 * z), Vector3(-.22, .73, .27 * z), .011, AT.steel); t.tube(Vector3(-.2, .72, .22 * z), Vector3(-.31, .73, .3 * z), .016, AT.rubber)
	t.tube(Vector3(-.1, .6, 0), Vector3(-.05, .6, 0), .03, AT.steel, 9, .042); t.tube(Vector3(-.05, .6, 0), Vector3(-.045, .6, 0), .042, AT.lamp, 9, .001)
	var last := Vector3.ZERO; for i in 7: var a := lerpf(.35, 2.2, i / 6.); var p := Vector3(cos(a), sin(a), 0) * .36; if i: t.tube(last, p, .022, AT.paint, 5); last = p
static func crank(t: Tubes): # turns round the hub
	t.tyre(Vector3(0, 0, .035), .085, .008, AT.steel, 14)
	for z in [-1., 1.]: t.tube(Vector3(0, 0, .05 * z), Vector3(0, -ARM * z, .075 * z), .01, AT.steel); t.tube(Vector3(-.045, -ARM * z, .11 * z), Vector3(.045, -ARM * z, .11 * z), .022, AT.rubber, 5)
	for i in 4: var a := i * PI / 2.; t.tube(Vector3(0, 0, .035), Vector3(cos(a) * .085, sin(a) * .085, .035), .008, AT.steel, 4)

static func add(game: Node): # as one more kind of vehicle, and the ones that stand about
	var r: Dictionary = INFO.duplicate(true); var t := Tubes.new(); frame(t); r.body_mesh = t.done(); t = Tubes.new(); wheel(t, Vector3.ZERO); r.wheel_mesh = t.done(); t = Tubes.new(); fork(t); r.fork_mesh = t.done(); t = Tubes.new(); crank(t); r.crank_mesh = t.done()
	var whole := SurfaceTool.new(); whole.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[r.body_mesh, Vector3.ZERO], [r.wheel_mesh, Vector3(.52, .33, 0)], [r.wheel_mesh, Vector3(-.52, .33, 0)], [r.fork_mesh, Vector3(.52, .33, 0)], [r.crank_mesh, HUB]]: whole.append_from(q[0], 0, Transform3D(Basis.IDENTITY, q[1]))
	r.near_mesh = whole.commit(); r.far_mesh = r.near_mesh; r.shell_mesh = null; r.door_mesh = null; game.rides["bike"] = r
	# where: beside the front doors of a few buildings one would cycle to. The same on every phone
	var C: Campus = game.campus; var n := 0; var colours := [0xb3202a, 0x1d3f8f, 0x1f7a45, 0x22242a, 0xd8a01c, 0x7a2f8f]
	for id in ["B0544", "B0489", "B0543", "B0496", "B0490", "Nnamdi Azikiwe Library", "Nkrumah", "Alvan Ikoku", "Eni Njoku", "Mary Slessor", "ICT Centre", "Princess Alexandra", "Balewa", "School of General Studies", "Faculty of Education UNN", "Chitis"]:
		for b in C.d.buildings:
			if b.id != id and not (b.n != "" and id in b.n): continue
			var l := Rooms.doors_of(b); if l.is_empty(): break
			var e: Array = l[l.size() / 2]; var o := Vector2(e[1].y, -e[1].x); var put := 0
			for way in [5.2, 4., 6.6, 2.6, 1.7]: for s in [3.4, -3.4, 4.6, -4.6, 6., -6., 8., -8.]:
				var p: Vector2 = e[0] + o * way + e[1] * s; if put > 1 or C.inside(p.x, p.y) or C.push(p, .95, []).distance_to(p) > .01 or C.push(p + o * 1.6, .5, []).distance_to(p + o * 1.6) > .01 or C.kind(p.x, p.y) == 2 or C.d.benches.any(func(q): return Vector2(q[0], q[1]).distance_to(p) < 3.2) or absf(C.floor_at(p.x + o.x, p.y + o.y) - C.floor_at(p.x - o.x, p.y - o.y)) > .5 or game.campus.d.parked.any(func(q): return Vector2(q[1], q[2]).distance_to(p) < 3.4): continue
				game.campus.d.parked.append(["bike", p.x, p.y, C.floor_at(p.x, p.y), o.angle(), colours[n % 6]]); n += 1; put += 1
			break
static func pictures() -> Array: # colour, and (paint, roughness, metal)
	var a := Image.create(64, 8, false, Image.FORMAT_RGB8); var b := Image.create(64, 8, false, Image.FORMAT_RGB8); var l := [[Color.BLACK, Color(1, .22, 0)], [Color(.05, .05, .055), Color(0, .85, 0)], [Color(.62, .63, .65), Color(0, .3, .9)], [Color(.07, .05, .04), Color(0, .55, 0)], [Color(.95, .93, .85), Color(0, .1, 0)], [Color(.6, .02, .02), Color(0, .1, 0)]]
	for i in 6: a.fill_rect(Rect2i(i * 8, 0, 8, 8), l[i][0]); b.fill_rect(Rect2i(i * 8, 0, 8, 8), l[i][1])
	return [ImageTexture.create_from_image(a), ImageTexture.create_from_image(b)]
