class_name Animals extends Node3D
# The birds that are common on the campus: white cattle egrets and doves on the grass, black and white crows. They live only near the player
# and fly off when somebody comes close. Which birds stand where is made up. One draw for each kind.
const KINDS := ["egret", "dove", "crow"]
const PACE := [.35, .3, .35] # walking, metres a second
const FEAR := [6.5, 4.6, 6.] # how close somebody may come
const STRIDE := [9., 20., 15.] # steps
const SWING := [.45, .5, .5]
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
		"egret":
			ball(s, V.call(0, .3, 0), Vector3(.17, .075, .065), W, 0., 0., 8, 5); stick(s, V.call(.12, .32, 0), V.call(.17, .47, 0), .03, .018, W, 3., .32); stick(s, V.call(.17, .47, 0), V.call(.18, .56, 0), .018, .02, W, 3., .32); ball(s, V.call(.2, .575, 0), Vector3(.04, .024, .02), W, 3., .32, 6, 3); stick(s, V.call(.23, .575, 0), V.call(.32, .56, 0), .011, .002, Color(.9, .7, .15), 3., .32)
			for e in [-1., 1.]: stick(s, V.call(0, .26, .025 * e), V.call(.01, 0, .025 * e), .009, .007, Color(.2, .2, .16), 1. if e > 0 else 2., .25); flat(s, [V.call(.11, .33, .05 * e), V.call(-.12, .32, .05 * e), V.call(.02, .33, .5 * e), V.call(-.12, .32, .05 * e), V.call(-.06, .33, .5 * e), V.call(.02, .33, .5 * e)], W * .95, 4.)
		"dove", "crow":
			var K := W if kind == "dove" else Color(.05, .05, .06)
			ball(s, V.call(0, .1, 0), Vector3(.1, .05, .045), W, 0., 0., 7, 4); ball(s, V.call(.085, .155, 0), Vector3(.032, .03, .024), K * 1.1, 3., .1, 6, 3); stick(s, V.call(.11, .15, 0), V.call(.135, .145, 0), .007, .002, Color(.2, .17, .15), 3., .1); flat(s, [V.call(-.07, .1, .03), V.call(-.07, .1, -.03), V.call(-.2, .08, .025), V.call(-.07, .1, -.03), V.call(-.2, .08, -.025), V.call(-.2, .08, .025)], K * .7)
			for e in [-1., 1.]: stick(s, V.call(0, .06, .02 * e), V.call(.005, 0, .02 * e), .006, .005, Color(.7, .3, .28) if kind == "dove" else K, 1. if e > 0 else 2., .06); flat(s, [V.call(.06, .12, .035 * e), V.call(-.07, .11, .035 * e), V.call(-.02, .12, .24 * e)], K * .72, 4.)
	return s.commit()

# ---------- who comes and goes
func reset(): all.clear(); wait = 0.
func most() -> int: return [6, 10, 14, 18, 22, 26][g.level]
func open(p: Vector2, k: int) -> bool: var q := campus.kind(p.x, p.y); return q == 3 or (q == 0 and k > 0)
func seen(p: Vector2) -> bool: return (p - g.pos).normalized().dot(Vector2.from_angle(g.yaw)) > .5
func add(first: bool):
	if g.time == 3 or g.weather.rain > .25: return
	var k: int = [0, 0, 1, 1, 2][rng.randi() % 5]
	for tries in 8:
		var p: Vector2 = g.pos + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(8. if first else 24., 52.); if not open(p, k) or (not first and p.distance_to(g.pos) < 34. and seen(p)): continue
		var n: int = [rng.randi_range(2, 4), rng.randi_range(3, 6), rng.randi_range(1, 3)][k]; var a := rng.randf() * TAU
		for i in n:
			var q := p + (Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(.5, 3.) if i else Vector2.ZERO); if not open(q, k) or all.size() >= most() + 4: continue
			var b := Beast.new(); b.kind = k; b.p = q; b.home = p; b.z = campus.floor_at(q.x, q.y); b.a = a + rng.randf_range(-1., 1.); b.way = b.a; b.t = rng.randf() * 3.; b.step = rng.randf() * 6.; b.size = rng.randf_range(.88, 1.14) * [1., 1., 1.55][k]; b.fresh = first
			b.tone = [Color(.97, .97, .94), Color(.62, .5, .46), Color.WHITE][k]; all.append(b)
		return

func step(dt: float):
	if g.pos.distance_to(here) > 60.: reset(); for i in 40: if all.size() < most(): add(true)
	here = g.pos; wait -= dt; if wait < 0. and all.size() < most() and g.mode != 2: wait = .5; add(false)
	var n := [0, 0, 0]; var fear := 2.6 if g.drive else 1.5 if g.vel.length() > 3. else 1.
	for i in range(all.size() - 1, -1, -1):
		var b := all[i]; var k := b.kind; var off: Vector2 = b.p - g.pos; var far := off.length()
		if far > 72. or b.fly > 6.: all.remove_at(i); continue
		b.t -= dt
		if b.rise == 0. and far < FEAR[k] * fear: # somebody is too close
			b.rise = rng.randf_range(2.2, 3.4); b.goal = 6.5; b.way = off.angle() + rng.randf_range(-.7, .7)
		if b.rise > 0.: b.fly += dt; b.z += b.rise * dt; b.head = lerpf(b.head, 0., dt * 5.)
		elif b.t < 0.: # stand and eat, or walk a little
			var stay: bool = rng.randf() < [.6, .5, .55][k]; b.goal = 0. if stay else PACE[k]; b.t = rng.randf_range(1.5, 6.)
			b.nod = [.8, .9, .9][k] if stay and rng.randf() < .75 else 0.; b.way = b.a + rng.randf_range(-1.3, 1.3) if b.p.distance_to(b.home) < 7. else (b.home - b.p).angle()
		b.v = move_toward(b.v, b.goal, dt * (14. if b.goal > 1.5 else 2.)); b.a = lerp_angle(b.a, b.way, minf(1., dt * (9. if b.v > 1.5 else 2.5))) if b.v > .05 else b.a
		if b.v > .02:
			var q := b.p + Vector2.from_angle(b.a) * b.v * dt
			if b.rise > 0. or (open(q, k) or (b.goal > 1.5 and campus.kind(q.x, q.y) == 1)): b.p = q; if b.rise == 0.: b.z = campus.floor_at(q.x, q.y)
			else: b.way = b.a + rng.randf_range(1.6, 3.); b.a = lerp_angle(b.a, b.way, .3); if b.goal > 1.5 and rng.randf() < .1: b.goal = 0.
			b.step += b.v / PACE[k] * STRIDE[k] * dt * (.34 if b.v > 1.5 else 1.)
		var bow := b.nod if b.v < .1 and b.rise == 0. else 0.
		if k > 0: bow *= maxf(0., sin(g.clock * 3.1 + b.size * 90.)) # pecking
		b.head = lerpf(b.head, bow, minf(1., dt * (14. if k > 0 else 3.)))
		if n[k] >= 16: continue
		var m := draw[k]; var j: int = n[k]; n[k] += 1; var B := Basis(Vector3.UP, b.a).scaled(Vector3.ONE * b.size); if b.rise > 0.: B = B * Basis(Vector3.BACK, .35)
		m.set_instance_transform(j, Transform3D(B, Vector3(b.p.x, b.z, -b.p.y))); m.set_instance_color(j, b.tone); m.set_instance_custom_data(j, Color(b.step, SWING[k] * minf(1., b.v / PACE[k]) if b.rise == 0. else 0., b.head, clampf(b.fly * 6., 0., 1.)))
	for k in 3: draw[k].visible_instance_count = n[k]; shapes[k].visible = n[k] > 0; shapes[k].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if g.level > 2 and k != 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
