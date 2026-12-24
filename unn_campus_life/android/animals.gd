class_name Animals extends Node3D
# Animals that are common around a Nigerian campus: goats and hens near the houses, rainbow lizards nodding by the walls, white
# cattle egrets and doves on the grass. They live only near the player and run or fly off when somebody comes close.
# Which animals stand where is made up. One draw for each kind.
const KINDS := ["goat", "hen", "chick", "lizard", "egret", "dove"]
const PACE := [.55, .4, .45, .9, .35, .3] # walking, metres a second
const DASH := [4.2, 3.4, 3., 3.6, 0., 0.] # running away
const FEAR := [3.4, 2.4, 2.2, 2.6, 6.5, 4.6] # how close somebody may come
const STRIDE := [7.5, 17., 26., 24., 9., 20.] # steps
const SWING := [.5, .6, .6, .7, .45, .5]
class Beast:
	var kind := 0; var p := Vector2.ZERO; var z := 0.; var a := 0.; var v := 0.; var goal := 0.; var way := 0.; var t := 0.; var step := 0.; var head := 0.; var nod := 0.; var fly := 0.; var rise := 0.; var size := 1.; var tone := Color.WHITE; var home := Vector2.ZERO; var fresh := true
var g: Node; var campus: Campus; var all: Array[Beast] = []; var draw: Array[MultiMesh] = []; var shapes: Array[MultiMeshInstance3D] = []; var rng := RandomNumberGenerator.new(); var wait := 0.; var here := Vector2(1e9, 0)

func _init(game: Node):
	g = game; campus = g.campus; rng.randomize(); var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/animals.gdshader")
	for k in KINDS:
		var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = body(k); m.instance_count = 16; m.visible_instance_count = 0; draw.append(m)
		var o := MultiMeshInstance3D.new(); o.name = k; o.multimesh = m; o.material_override = mat; o.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 1500, 8000)); add_child(o); shapes.append(o)

# ---------- shapes, looking along x
func ball(s: SurfaceTool, c: Vector3, r: Vector3, k: Color, part := 0., joint := 0., n := 7, rows := 4):
	var P := func(i: int, j: int) -> Vector3: var e := PI * j / rows; var f := TAU * i / n; return Vector3(cos(e), sin(e) * cos(f), sin(e) * sin(f))
	for i in n: for j in rows:
		for q in [[i, j], [i, j + 1], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i + 1, j]]: var d: Vector3 = P.call(q[0], q[1]); s.set_normal((d / r).normalized()); s.set_color(k * (.86 + .14 * d.y)); s.set_uv(Vector2(part, joint)); s.add_vertex(c + d * r)
func stick(s: SurfaceTool, a: Vector3, b: Vector3, w0: float, w1: float, k: Color, part := 0., joint := 0.):
	var d := (b - a).normalized(); var x := d.cross(Vector3(.3, .2, 1.)).normalized(); var y := d.cross(x)
	for i in 4: for q in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]: var e: Vector3 = x * cos(q[0] * PI / 2.) + y * sin(q[0] * PI / 2.); s.set_normal(e); s.set_color(k); s.set_uv(Vector2(part, joint)); s.add_vertex((b if q[1] else a) + e * (w1 if q[1] else w0))
func flat(s: SurfaceTool, v: Array, k: Color, part := 0., joint := 0.): for q in v: s.set_normal(Vector3.UP); s.set_color(k); s.set_uv(Vector2(part, joint)); s.add_vertex(q)
func body(kind: String) -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var W := Color.WHITE; var V := func(x, y, z): return Vector3(x, y, z)
	match kind:
		"goat": # short legs, round belly, small horns
			ball(s, V.call(-.02, .42, 0), Vector3(.33, .165, .15), W, 0., 0., 9, 6); ball(s, V.call(.2, .46, 0), Vector3(.16, .16, .12), W); ball(s, V.call(-.24, .45, 0), Vector3(.14, .15, .13), W)
			stick(s, V.call(.27, .48, 0), V.call(.42, .66, 0), .085, .055, W, 3., .5); ball(s, V.call(.47, .68, 0), Vector3(.12, .062, .055), W, 3., .5); ball(s, V.call(.565, .655, 0), Vector3(.045, .035, .035), Color(.45, .4, .38), 3., .5, 5, 3)
			for e in [-1., 1.]:
				stick(s, V.call(.43, .73, .025 * e), V.call(.34, .84, .045 * e), .014, .004, Color(.35, .32, .28), 3., .5); flat(s, [V.call(.42, .7, .045 * e), V.call(.36, .7, .05 * e), V.call(.37, .63, .15 * e)], W * .8, 3., .5); ball(s, V.call(.5, .7, .048 * e), Vector3.ONE * .012, Color(.05, .04, .03), 3., .5, 4, 2)
				stick(s, V.call(.2, .4, .075 * e), V.call(.2, 0, .075 * e), .038, .02, W * .75, 1. if e > 0 else 2., .4); stick(s, V.call(-.25, .4, .075 * e), V.call(-.25, 0, .075 * e), .045, .02, W * .75, 2. if e > 0 else 1., .4)
			stick(s, V.call(-.36, .5, 0), V.call(-.44, .6, 0), .03, .012, W)
		"hen", "chick":
			var red := Color(.8, .1, .07) if kind == "hen" else W; var leg := Color(.85, .65, .25)
			ball(s, V.call(0, .2, 0), Vector3(.14, .1, .085), W, 0., 0., 8, 5); stick(s, V.call(.08, .22, 0), V.call(.14, .34, 0), .05, .028, W, 3., .22); ball(s, V.call(.15, .355, 0), Vector3(.035, .034, .028), W, 3., .22, 6, 3); stick(s, V.call(.18, .355, 0), V.call(.215, .345, 0), .012, .002, leg, 3., .22)
			flat(s, [V.call(-.1, .23, .03), V.call(-.1, .23, -.03), V.call(-.24, .36, 0), V.call(-.08, .28, 0), V.call(-.12, .2, 0), V.call(-.25, .33, 0)], W * .6)
			if kind == "hen": flat(s, [V.call(.12, .38, 0), V.call(.18, .38, 0), V.call(.15, .42, 0), V.call(.17, .34, 0), V.call(.19, .34, 0), V.call(.18, .31, 0)], red, 3., .22)
			for e in [-1., 1.]:
				stick(s, V.call(0, .13, .035 * e), V.call(.01, 0, .035 * e), .012, .008, leg, 1. if e > 0 else 2., .13); flat(s, [V.call(-.03, .005, .02 * e), V.call(.05, .005, .06 * e), V.call(.05, .005, .02 * e)], leg, 1. if e > 0 else 2., .13); flat(s, [V.call(.08, .25, .08 * e), V.call(-.1, .24, .08 * e), V.call(-.06, .19, .3 * e)], W * .8, 4.)
		"lizard": # a male agama: orange head, blue body, banded tail
			var o := Color(1., .42, .08); var b := Color(.12, .16, .42); ball(s, V.call(0, .05, 0), Vector3(.1, .026, .034), b, 3., .02, 7, 5); ball(s, V.call(.125, .068, 0), Vector3(.045, .024, .028), o, 3., .02, 6, 4)
			stick(s, V.call(-.08, .045, 0), V.call(-.2, .025, 0), .02, .012, Color(.75, .78, .85), 0.); stick(s, V.call(-.2, .025, 0), V.call(-.28, .015, 0), .012, .008, o, 0.); stick(s, V.call(-.28, .015, 0), V.call(-.36, .01, 0), .008, .002, b * .6, 0.)
			for e in [-1., 1.]: for f in [.06, -.06]: stick(s, V.call(f, .045, .025 * e), V.call(f + .01, .035, .07 * e), .01, .008, b, 1. if e * f > 0 else 2., .04); stick(s, V.call(f + .01, .035, .07 * e), V.call(f + .03, 0, .08 * e), .008, .006, b, 1. if e * f > 0 else 2., .04)
		"egret":
			ball(s, V.call(0, .3, 0), Vector3(.17, .075, .065), W, 0., 0., 8, 5); stick(s, V.call(.12, .32, 0), V.call(.17, .47, 0), .03, .018, W, 3., .32); stick(s, V.call(.17, .47, 0), V.call(.18, .56, 0), .018, .02, W, 3., .32); ball(s, V.call(.2, .575, 0), Vector3(.04, .024, .02), W, 3., .32, 6, 3); stick(s, V.call(.23, .575, 0), V.call(.32, .56, 0), .011, .002, Color(.9, .7, .15), 3., .32)
			for e in [-1., 1.]: stick(s, V.call(0, .26, .025 * e), V.call(.01, 0, .025 * e), .009, .007, Color(.2, .2, .16), 1. if e > 0 else 2., .25); flat(s, [V.call(.11, .33, .05 * e), V.call(-.12, .32, .05 * e), V.call(.02, .33, .5 * e), V.call(-.12, .32, .05 * e), V.call(-.06, .33, .5 * e), V.call(.02, .33, .5 * e)], W * .95, 4.)
		"dove":
			ball(s, V.call(0, .1, 0), Vector3(.1, .05, .045), W, 0., 0., 7, 4); ball(s, V.call(.085, .155, 0), Vector3(.032, .03, .024), W * 1.1, 3., .1, 6, 3); stick(s, V.call(.11, .15, 0), V.call(.135, .145, 0), .007, .002, Color(.2, .17, .15), 3., .1); flat(s, [V.call(-.07, .1, .03), V.call(-.07, .1, -.03), V.call(-.2, .08, .025), V.call(-.07, .1, -.03), V.call(-.2, .08, -.025), V.call(-.2, .08, .025)], W * .7)
			for e in [-1., 1.]: stick(s, V.call(0, .06, .02 * e), V.call(.005, 0, .02 * e), .006, .005, Color(.7, .3, .28), 1. if e > 0 else 2., .06); flat(s, [V.call(.06, .12, .035 * e), V.call(-.07, .11, .035 * e), V.call(-.02, .12, .24 * e)], W * .72, 4.)
	return s.commit()

# ---------- who comes and goes
func reset(): all.clear(); wait = 0.
func most() -> int: return [8, 12, 18, 24, 30, 34][g.level]
func open(p: Vector2, k: int) -> bool: var q := campus.kind(p.x, p.y); return q == 3 or (q == 0 and k in [1, 2, 3, 5])
func seen(p: Vector2) -> bool: return (p - g.pos).normalized().dot(Vector2.from_angle(g.yaw)) > .5
func add(first: bool):
	var night: bool = g.time == 3; var wet: bool = g.weather.rain > .25; var k: int = [0, 0, 1, 1, 3, 3, 4, 4, 5, 5][rng.randi() % 10]
	if (night and k != 0) or (wet and k in [3, 5]): return
	for tries in 8:
		var reach := 30. if k in [2, 3] else 52.; var p: Vector2 = g.pos + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(7. if first or k == 3 else 24., reach); if not open(p, k) or (not first and p.distance_to(g.pos) < 34. and seen(p) and k != 3): continue
		if k in [0, 1, 3]: # goats and hens stay near homes, lizards near any wall
			var ok := false; for b in campus.buildings_near(p): if Vector2(b.x, b.y).distance_to(p) < sqrt(b.a) * .5 + (6. if k == 3 else 30.) and (k == 3 or b.k in ["bungalow", "small shop or shed"]): ok = true; break
			if not ok: continue
		var n: int = [rng.randi_range(2, 4), 1, 0, 1, rng.randi_range(2, 4), rng.randi_range(3, 6)][k]; var a := rng.randf() * TAU
		for i in n + (rng.randi_range(2, 4) if k == 1 else 0):
			var kind := 2 if k == 1 and i else k; var q := p + (Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(.5, 1. if kind == 2 else 3.) if i else Vector2.ZERO); if not open(q, k) or all.size() >= most() + 4: continue
			var b := Beast.new(); b.kind = kind; b.p = q; b.home = p; b.z = campus.floor_at(q.x, q.y); b.a = a + rng.randf_range(-1., 1.); b.way = b.a; b.t = rng.randf() * 3.; b.step = rng.randf() * 6.; b.size = rng.randf_range(.88, 1.14) * [1., 1., .42, 1.05, 1., 1.][kind]; b.fresh = first
			b.tone = [[Color(.52, .42, .34), Color(.9, .87, .8), Color(.16, .13, .12), Color(.7, .61, .51)][rng.randi() % 4], [Color(.6, .42, .3), Color(.93, .91, .86), Color(.2, .16, .14), Color(.76, .65, .5)][rng.randi() % 4], Color(.93, .85, .62), Color.WHITE, Color(.97, .97, .94), Color(.62, .5, .46)][kind]; all.append(b)
		return

func step(dt: float):
	if g.pos.distance_to(here) > 60.: reset(); for i in 40: if all.size() < most(): add(true)
	here = g.pos; wait -= dt; if wait < 0. and all.size() < most() and g.mode != 2: wait = .5; add(false)
	var n := [0, 0, 0, 0, 0, 0]; var fear := 2.6 if g.drive else 1.5 if g.vel.length() > 3. else 1.
	for i in range(all.size() - 1, -1, -1):
		var b := all[i]; var k := b.kind; var off: Vector2 = b.p - g.pos; var far := off.length()
		if far > 72. or b.fly > 6.: all.remove_at(i); continue
		b.t -= dt
		if b.rise == 0. and far < FEAR[k] * fear: # somebody is too close
			if k > 3: b.rise = rng.randf_range(2.2, 3.4); b.goal = 6.5; b.way = off.angle() + rng.randf_range(-.7, .7)
			elif b.goal < 1.5: b.goal = DASH[k]; b.way = off.angle() + rng.randf_range(-.8, .8); b.t = rng.randf_range(.7, 1.6)
		if b.rise > 0.: b.fly += dt; b.z += b.rise * dt; b.head = lerpf(b.head, 0., dt * 5.)
		elif b.t < 0.: # stand and eat, or walk a little
			var stay: bool = rng.randf() < [.6, .5, .4, .8, .6, .5][k]; b.goal = 0. if stay else PACE[k]; b.t = rng.randf_range(1.5, 6.) if k != 3 else rng.randf_range(.8, 4.) if stay else rng.randf_range(.2, .6); if k == 3 and not stay: b.goal = 2.2
			b.nod = [.95, 1.15, 1.1, .3, .8, .9][k] if stay and rng.randf() < .75 else 0.; b.way = b.a + rng.randf_range(-1.3, 1.3) if b.p.distance_to(b.home) < 7. else (b.home - b.p).angle()
		b.v = move_toward(b.v, b.goal, dt * (14. if b.goal > 1.5 else 2.)); b.a = lerp_angle(b.a, b.way, minf(1., dt * (9. if b.v > 1.5 else 2.5))) if b.v > .05 else b.a
		if b.v > .02:
			var q := b.p + Vector2.from_angle(b.a) * b.v * dt
			if b.rise > 0. or (open(q, k) or (b.goal > 1.5 and campus.kind(q.x, q.y) == 1)): b.p = q; if b.rise == 0.: b.z = campus.floor_at(q.x, q.y)
			else: b.way = b.a + rng.randf_range(1.6, 3.); b.a = lerp_angle(b.a, b.way, .3); if b.goal > 1.5 and rng.randf() < .1: b.goal = 0.
			b.step += b.v / PACE[k] * STRIDE[k] * dt * (.34 if b.v > 1.5 else 1.)
		var bow := b.nod if b.v < .1 and b.rise == 0. else 0.
		if k in [1, 2, 5]: bow *= maxf(0., sin(g.clock * 3.1 + b.size * 90.)) # pecking
		elif k == 3: bow = -absf(sin(g.clock * 5.5)) * bow if fmod(g.clock + b.size * 50., 5.) < 2.2 else 0. # the lizard's nodding
		b.head = lerpf(b.head, bow, minf(1., dt * (14. if k in [1, 2, 3, 5] else 3.)))
		if n[k] >= 16: continue
		var m := draw[k]; var j: int = n[k]; n[k] += 1; var B := Basis(Vector3.UP, b.a).scaled(Vector3.ONE * b.size); if b.rise > 0.: B = B * Basis(Vector3.BACK, .35)
		m.set_instance_transform(j, Transform3D(B, Vector3(b.p.x, b.z, -b.p.y))); m.set_instance_color(j, b.tone); m.set_instance_custom_data(j, Color(b.step, SWING[k] * minf(1., b.v / PACE[k]) if b.rise == 0. else 0., b.head, clampf(b.fly * 6., 0., 1.) if k > 3 else .8 if k == 1 and b.v > 1.5 else 0.))
	for k in 6: draw[k].visible_instance_count = n[k]; shapes[k].visible = n[k] > 0; shapes[k].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if g.level > 2 and k < 5 and k != 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
