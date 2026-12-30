class_name Crowd extends Node3D
# Students on foot: walking along the real roads and paths, talking in groups, on the phone, sitting on benches and on the grass.
# They only exist near the player. Everybody of one kind is drawn together, so a busy road costs a handful of draws.
const WHO := ["man1", "man2", "man3", "woman1", "woman2"]
const CLIPS := ["idle", "walk", "jog", "talk", "listen", "phone", "walkphone", "sit", "ground", "wave", "drive", "run", "low", "sneak", "jump", "roll", "climb", "dance", "dance2"] # those after "drive" are only for real players (net.gd)
const SHIRTS := [0xf2f2ee, 0x2b4a7a, 0x9c2f2f, 0x1f6a4a, 0xd9a62e, 0x26282c, 0x7fa8c9, 0xb8683a, 0x6b4a86, 0xd8c7a4, 0x4f6f3a, 0xc76f86, 0x3c8f92, 0xe7e2d2]
class Someone:
	var who := 0; var shirt := Color.WHITE; var bright := 1.; var size := 1.
	var p := Vector2.ZERO; var z := 0.; var a := 0.; var v := 0.; var want := 1.4
	var clip := 0; var t := 0.; var old := 0; var ot := 0.; var mixed := 1.
	var job := 0 # 0 walking, 1 standing, 2 on a bench, 3 on the ground
	var edge := 0; var to := 0; var side := 1.; var stray := 0.; var stuck := 0.; var hurry := 0.; var away := Vector2.ZERO; var turn := 0; var hello := 0.; var leap := 0.; var mark := Vector2.ZERO; var bag := false; var was := 0.; var lean := 0.; var stare = null; var down := 0.; var fly := Vector2.ZERO; var up := 0.
	var base := 0; var seat := -1; var team := []; var talks := 0.; var far := 0.
var g: Node; var campus: Campus
var folk: Array[Someone] = []; var guests: Array[Someone] = [] # guests: real players, see net.gd
var riders := [] # riders: [kind, place, clip, time, shirt] of people in open vehicles
var taken := {} # bench seats in use
var info := []; var draw := [] # draw: per kind [near, far]
var links := []; var squares := {}; var P: PackedVector2Array; var E: PackedFloat32Array
var want := 0; var fresh := true; var tick := 0; var rng := RandomNumberGenerator.new()

func _init(game: Node):
	g = game; campus = g.campus; rng.randomize(); P = campus.d.net.p; E = campus.d.net.e
	for i in P.size(): links.append(PackedInt32Array())
	for k in E.size() / 6:
		var a := int(E[k * 6]); var b := int(E[k * 6 + 1]); links[a].append(k); links[b].append(k)
		var n := ceili(P[a].distance_to(P[b]) / 25.) + 1; for i in n + 1: var c := Vector2i((P[a].lerp(P[b], float(i) / n) / 40.).floor()); if not squares.has(c): squares[c] = {}
		for i in n + 1: squares[Vector2i((P[a].lerp(P[b], float(i) / n) / 40.).floor())][k] = true
	var f := FileAccess.open_compressed("res://models/crowd.dat", FileAccess.READ, FileAccess.COMPRESSION_ZSTD); var all: Dictionary = f.get_var(); var sh: Shader = load("res://shaders/crowd.gdshader")
	for w in WHO:
		var q: Dictionary = all[w]; var im := Image.create_from_data(q.wide, q.rows, false, Image.FORMAT_RGBAH, q.data); var tex := ImageTexture.create_from_image(im); var l := []; for c in CLIPS: var e: Dictionary = q.clips[c]; l.append([float(e.row), float(e.n), float(e.T), float(e.speed), float(e.hips)])
		info.append(l); var two := []
		for i in 2:
			var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = with_bag(load("res://models/crowd_%s_%d.res" % [w, i])); m.instance_count = 24; m.visible_instance_count = 0
			var s := ShaderMaterial.new(); s.shader = sh; s.set_shader_parameter("pic", load("res://models/crowd_%s.png" % w)); s.set_shader_parameter("turns", tex); s.set_shader_parameter("fine", i == 0)
			var o := MultiMeshInstance3D.new(); o.multimesh = m; o.material_override = s; o.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 1500, 8000)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); two.append(m)
		draw.append(two)

# a school bag on the back and its two straps, joined to the shape so that it costs nothing extra to draw. Who carries one: the shirt colour's alpha
func with_bag(m: ArrayMesh) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var U: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var B: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var n := V.size()
	var back := 0.; var bone := Vector2.ZERO; for i in n: if absf(V[i].x) < .07 and V[i].y > 1.12 and V[i].y < 1.34 and V[i].z < back: back = V[i].z; bone = B[i]
	var skin := func(x: float, y: float, front: bool) -> float: # how far out the body is there
		var z := -9.; for i in n: if absf(V[i].x - x) < .035 and absf(V[i].y - y) < .045: z = maxf(z, V[i].z if front else -V[i].z)
		return z if z > -9. else .1
	var put := func(p: Array, uv: Array):
		var o := V.size(); var d: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized(); for k in 4: V.append(p[k]); N.append(d); U.append(uv[k]); B.append(bone)
		I.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	var z := back + .01; var P := [] # rounded box: rings from the back of the person outwards
	for q in [[0., .14, .2], [.09, .15, .21], [.13, .125, .18]]: var r := []; for c in [[-1, -1], [-1, 1], [1, 1], [1, -1]]: r.append(Vector3(c[0] * q[1], 1.2 + c[1] * q[2], z - q[0])); P.append(r)
	var uv := [Vector2(3, 3), Vector2(3, 4), Vector2(4, 4), Vector2(4, 3)]
	for k in 2: for i in 4: var j := (i + 1) % 4; put.call([P[k][i], P[k][j], P[k + 1][j], P[k + 1][i]], [Vector2(3, 3), Vector2(3, 3.2), Vector2(3.2, 3.2), Vector2(3.2, 3)])
	put.call([P[2][3], P[2][2], P[2][1], P[2][0]], uv)
	for s in [-1., 1.]: # straps: over the shoulder and down the chest
		var l := []; for y in [1.02, 1.14, 1.26, 1.38]: l.append(Vector3(s * (.105 + .02 * (1.38 - y)), y, skin.call(s * .11, y, true) + .008))
		l.append(Vector3(s * .1, 1.47, .02)); l.append(Vector3(s * .09, 1.4, z))
		for k in 5: var h := Vector3(.019, 0, 0); put.call([l[k] - h, l[k] + h, l[k + 1] + h, l[k + 1] - h], [Vector2(3, 3), Vector2(3, 3.1), Vector2(3.1, 3.1), Vector2(3.1, 3)])
	a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_TEX_UV2] = B; a[Mesh.ARRAY_INDEX] = I; a[Mesh.ARRAY_TANGENT] = null
	var r := ArrayMesh.new(); r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return r

func edges_near(p: Vector2, r: int) -> Array:
	var l := {}; var c := Vector2i((p / 40.).floor())
	for i in range(-r, r + 1): for j in range(-r, r + 1): l.merge(squares.get(c + Vector2i(i, j), {}))
	return l.keys()
func seen(p: Vector2) -> bool: return (p - g.pos).normalized().dot(Vector2.from_angle(g.yaw)) > .45
func clear_at(p: Vector2, r := .4) -> bool: return campus.kind(p.x, p.y) != 2 and campus.push(p, r, g.near_rides()).distance_squared_to(p) < 1e-4

# ---------- who comes and goes
func reset(): # after travelling somewhere else
	folk.clear(); taken.clear(); fresh = true
func somebody() -> Someone:
	var s := Someone.new(); s.who = [0, 1, 3, 4, 0, 1, 3, 4, 3, 4, 2][rng.randi() % 11]; s.shirt = Color.hex((SHIRTS[rng.randi() % SHIRTS.size()] << 8) | 255).lerp(Color.WHITE, .04); s.bright = rng.randf_range(.78, 1.12); s.size = rng.randf_range(.96, 1.04); s.t = rng.randf() * 5.; s.bag = rng.randf() < .42; return s
func put(s: Someone): s.z = campus.floor_at(s.p.x, s.p.y); s.base = s.clip; folk.append(s)
func add_some():
	var near := 5. if fresh else 26.; var reach := 62.; var kind := rng.randf(); var home: Vector2 = g.pos
	if kind < .58: # someone walking
		var l := edges_near(home, 2); if l.is_empty(): return
		for tries in 6:
			var k: int = l[rng.randi() % l.size()]; if E[k * 6 + 2] < 5. and E[k * 6 + 3] == 1. and rng.randf() < .5: continue
			var a := P[int(E[k * 6])]; var b := P[int(E[k * 6 + 1])]; var s := somebody(); s.edge = k; s.to = int(E[k * 6 + rng.randi() % 2]); s.side = 1. if rng.randf() < .5 else -1.; s.stray = rng.randf_range(-.35, .5)
			var d := (P[s.to] - (a if P[s.to] == b else b)).normalized(); s.p = a.lerp(b, rng.randf()) + Vector2(d.y, -d.x) * lane(s); var q := s.p.distance_to(home); if q < near or q > reach or (not fresh and q < 44. and seen(s.p)) or not clear_at(s.p): continue
			s.a = d.angle(); s.want = rng.randf_range(1.2, 1.55); s.clip = 1; var e := rng.randf(); if e < .16: s.clip = 6
			elif e > (.6 if g.weather.rain > .3 else .95) and (g.time != 1 or g.weather.rain > .3): s.clip = 2; s.want = 3.2
			put(s)
			if e > .5 and e < .8 and folk.size() < want: # a friend alongside
				var f := somebody(); f.edge = k; f.to = s.to; f.side = s.side; f.stray = s.stray + .75; f.p = s.p + Vector2(d.y, -d.x) * s.side * .75; f.a = s.a; f.want = s.want; f.clip = 1; if clear_at(f.p): put(f)
			return
	elif kind < .74: # on a bench
		var l: Array = campus.d.benches
		for tries in 40:
			var i := rng.randi() % l.size(); var b: Array = l[i]; var m := Vector2(b[0], b[1]); var q := m.distance_to(home); if q < near or q > reach or (not fresh and seen(m) and q < 40.): continue
			for side in 2:
				var key := i * 2 + side; if taken.has(key) or (g.moves.bench == i) or rng.randf() < .3: continue
				var s := somebody(); s.job = 2; s.p = m + Vector2.from_angle(b[3]) * (.5 if side else -.5); s.a = b[3] - PI / 2; s.clip = 7; s.seat = key; taken[key] = true; put(s); s.z = b[2] - .06
			return
	else: # a group talking, or resting on the grass
		for tries in 10:
			var m: Vector2 = home + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(near + 2., reach - 6.); var k := campus.kind(m.x, m.y); if k == 1 or k == 2 or (not fresh and seen(m) and m.distance_to(home) < 44.) or not clear_at(m, 1.3): continue
			var life := false; for i in 8: var q := m + Vector2.from_angle(i * PI / 4.) * 9.; if campus.kind(q.x, q.y) in [1, 2]: life = true
			if not life: continue
			var down: bool = k == 3 and rng.randf() < .4 and g.time < 3; var n := rng.randi_range(2, 4); var team := []; var turn := rng.randf() * TAU
			for i in n:
				var s := somebody(); if down and s.who == 2: s.who = 1
				s.job = 3 if down else 1; var u := turn + TAU * i / n + rng.randf_range(-.2, .2); s.p = m + Vector2.from_angle(u) * (.95 if down else .5 + n * .09); s.a = u + PI; s.clip = 8 if down else 4 if i else 3; team.append(s); s.team = team; s.talks = rng.randf_range(3., 7.); put(s)
			return
func lane(s: Someone) -> float: # how far beside the middle of the road
	var w := E[s.edge * 6 + 2]; return s.side * ((w / 2. + 1. if E[s.edge * 6 + 3] == 0. else w / 2. - .8 if w > 3. else .35) + s.stray)

func change(s: Someone, c: int):
	if s.clip == c: return
	s.old = s.clip; s.ot = s.t; s.clip = c; s.t = fmod(s.t, info[s.who][c][2]); s.mixed = 0.

# ---------- each picture
func step(dt: float):
	if g.indoors: show_all(); return
	tick += 1; var full: int = roundi(want * g.weather.busy())
	if fresh: for i in full * 3: if folk.size() < full: add_some()
	fresh = false
	if folk.size() < full and tick % 6 == 0: add_some()
	var here: Vector2 = g.pos; var cars: Array = g.traffic.close if g.traffic else []; var gone := false
	for i in folk.size():
		var s: Someone = folk[i]; s.far = s.p.distance_to(here); var k: Array = info[s.who][s.clip]
		s.t += dt * (maxf(.4, s.v / k[3]) if k[3] > 0. else 1.); if s.mixed < 1.: s.mixed = minf(1., s.mixed + dt * 4.)
		if (i + tick) % 20 == 0 and (s.far > 84. or (s.far > 60. and not seen(s.p)) or folk.size() > full + 3 and s.far > 30. and not seen(s.p)): s.far = 1e9; gone = true; if s.seat >= 0: taken.erase(s.seat); continue
		if s.hello > 0.:
			s.hello -= dt; if s.job < 2: s.a = lerp_angle(s.a, ((here if s.stare == null else s.stare) - s.p).angle(), minf(1., dt * 5.))
			if s.hello <= 0.: change(s, s.base); s.stare = null
			s.v = 0.; continue
		if s.down > 0.: tumble(s, dt); continue
		if s.far < 40. and s.job != 2 and knocked(s, cars): continue
		if s.job < 2 and s.far < 40. and dodge(s, cars, dt): continue
		match s.job:
			0: walk(s, dt, i, here, cars)
			1:
				s.talks -= dt; if s.talks < 0. and s.team.size() > 1: # the next one speaks
					for q in s.team: q.talks = rng.randf_range(3., 8.); change(q, 4 if rng.randf() < .8 else 0)
					var q: Someone = s.team[rng.randi() % s.team.size()]; change(q, 3); q.base = 3
	if gone: folk = folk.filter(func(s): return s.far < 1e8)
	show_all()

# somebody who did not get away in time: thrown, lies for a moment, sits up, stands up again and stares after the car
func knocked(s: Someone, cars: Array) -> bool:
	for c in cars:
		if absf(c.v) < 3.2 or c.dist > 60.: continue
		var r: Vector2 = (s.p - c.p).rotated(-c.a); if absf(r.x) > c.hl + .3 or absf(r.y) > c.hw + .24 or r.x * signf(c.v) < 0. or absf(c.z - s.z) > 1.4: continue
		s.fly = Vector2.from_angle(c.a) * c.v * .75 + Vector2(0, signf(r.y) * 1.2).rotated(c.a); s.up = 1.4 + absf(c.v) * .16; s.down = 5.; s.a = (-s.fly).angle(); s.v = 0.; change(s, 14); s.t = .45; s.leap = 0.; s.hello = 0.; g.fx.thud(.4 if c.dist < 12. else .15); gawk(s.p, .4); return true
	return false
func tumble(s: Someone, dt: float):
	s.down -= dt; s.p = campus.push(s.p + s.fly * dt, .3, []); var fl := campus.floor_at(s.p.x, s.p.y); s.up -= 12. * dt; s.z += s.up * dt; if s.z <= fl: s.z = fl; s.up = maxf(0., -s.up * .2) if s.up < -2. else 0.; s.fly = s.fly.move_toward(Vector2.ZERO, dt * (8. + s.fly.length()))
	if s.down > 1.6: s.t = .45
	elif s.down > .8: change(s, 8)
	else: change(s, 0)
	if s.down <= 0.: s.stare = g.pos; s.hello = 3.; s.leap = -3.; s.down = 0.; change(s, 9 if rng.randf() < .5 else 0)

# a jump out of the way when something comes too fast to walk aside
func dodge(s: Someone, cars: Array, dt: float) -> bool:
	if s.leap > 0.:
		s.leap -= dt; s.v = 3.4 if s.leap > .25 else 0.; s.p = campus.push(s.p + s.away * s.v * dt, .34, []); s.z = campus.floor_at(s.p.x, s.p.y); if s.leap <= 0.: change(s, s.base); s.v = 0.; s.leap = -3.
		return true
	s.leap = minf(0., s.leap + dt); if s.leap < 0.: return false # not twice in a row
	for c in cars:
		if absf(c.v) < 5.: continue
		var r: Vector2 = (s.p - c.p).rotated(-c.a); var x: float = r.x * signf(c.v); if x < 0. or x > c.hl + .5 + absf(c.v) * .4 or absf(r.y) > c.hw + .3: continue
		s.away = Vector2(0, 1. if r.y > 0. else -1.).rotated(c.a); s.a = s.away.angle(); s.leap = 1.15; change(s, 15); s.t = 0.; return true
	return false
func gawk(at: Vector2, hard: float): # people turn to look at a crash, some take a picture
	for s in folk: if s.job < 2 and s.leap <= 0. and s.p.distance_to(at) < 16. + hard * 22. and s.p.distance_to(at) > 2.5: s.stare = at; s.hello = rng.randf_range(3., 5. + hard * 6.); change(s, 5 if rng.randf() < .35 else 0)

func walk(s: Someone, dt: float, i: int, here: Vector2, cars: Array):
	var k := s.edge * 6; var B := P[s.to]; var A := P[int(E[k])] if int(E[k + 1]) == s.to else P[int(E[k + 1])]; var d := B - A; var L := d.length(); d /= maxf(L, .01); var along := (s.p - A).dot(d)
	if along > L - 1.4:
		var l: PackedInt32Array = links[s.to]; var n: int = l[rng.randi() % l.size()]; if n == s.edge and l.size() > 1: n = l[(l.find(n) + 1) % l.size()]
		var was := s.to; s.edge = n; s.to = int(E[n * 6]) if int(E[n * 6 + 1]) == was else int(E[n * 6 + 1]); return
	var to := A + d * minf(along + 2.6, L + .5) + Vector2(d.y, -d.x) * lane(s) - s.p; var speed := s.want
	if s.hurry > 0.: s.hurry -= dt; to = s.away; speed = 3.6
	else:
		for c in cars: # get out of the way of anything that drives
			var r: Vector2 = (s.p - c.p).rotated(-c.a); var ahead: float = c.hl + .6 + absf(c.v) * .9; if absf(c.v) > .8 and r.x * signf(c.v) > -c.hl and r.x * signf(c.v) < ahead and absf(r.y) < c.hw + .55: s.hurry = .7; s.away = Vector2(0, 1. if r.y > 0. else -1.).rotated(c.a) * 3. + d * .3; break
		var e := here - s.p; var m := e.length(); if m < 1.8 and m > .01 and e.dot(to) > 0.: to += Vector2(e.y, -e.x) / m * (1.8 - m) * 3. * (1. if e.cross(to) < 0. else -1.)
		if (i + tick) % 9 == 0: # step aside for one another
			for o in folk: if o != s and absf(o.p.x - s.p.x) < 1.3 and absf(o.p.y - s.p.y) < 1.3: var q := (o.p - s.p).rotated(-s.a); if q.x > 0. and absf(q.y) < .5 and absf(wrapf(o.a - s.a, -PI, PI)) > .8: s.stray = clampf(s.stray + (.5 if q.y * s.side > 0. else -.5) * (1. if s.side > 0. else 1.), -.6, 1.6)
	var turn := wrapf(to.angle() - s.a, -PI, PI); s.a += clampf(turn, -5. * dt, 5. * dt); if absf(turn) > 1.2: speed *= .45
	s.v += (speed - s.v) * minf(1., dt * 4.); s.p += Vector2.from_angle(s.a) * s.v * dt
	if s.far < 26. or (i + tick) % 4 == 0:
		s.p = campus.push(s.p, .34, g.near_rides() if s.far < 18. else []); s.stuck = maxf(0., s.stuck + (dt if s.p.distance_to(s.mark) < s.v * dt * .35 * (1. if s.far < 26. else 4.) else -dt) * (1. if s.far < 26. else 4.)); s.mark = s.p
		if s.stuck > .9: s.stuck = 0.; s.turn += 1; s.stray -= .9 if s.turn % 3 else 0.; if s.turn % 3 == 0: s.side = -s.side; s.stray = 0.; if s.turn > 8: s.to = int(E[k]) if s.to == int(E[k + 1]) else int(E[k + 1]); s.turn = 0
	var z := campus.floor_at(s.p.x, s.p.y); s.z += (z - s.z) * minf(1., dt * 10.)
	if s.v > 2.3: change(s, 2)
	elif s.clip == 2: change(s, 1 if s.base == 2 else s.base)

func show_all():
	var eye: Vector2 = Vector2(g.cam.position.x, -g.cam.position.z); var dir := Vector2(-g.cam.basis.z.x, g.cam.basis.z.z).normalized(); var lim: float = 0. if g.level < 0 else [8., 10., 13., 17., 21., 25.][g.level]; var reach: float = 90.; var n := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	for s: Someone in guests + (g.indoors.folk if g.indoors else folk):
		var q := s.p - eye; var m := q.length(); if m > reach or (m > 7. and q.dot(dir) < m * .5): continue
		var i := s.who * 2 + int(m > lim); if n[i] >= 24: continue
		var k: Array = info[s.who]; var c: Array = k[s.clip]; var M: MultiMesh = draw[s.who][i % 2]; var j: int = n[i]; n[i] += 1; var row: float = c[0] + fmod(s.t / c[2], 1.) * c[1]; var two := row; var part := 0.
		if s.mixed < 1.: var o: Array = k[s.old]; two = o[0] + fmod(s.ot / o[2], 1.) * o[1]; part = 1. - s.mixed
		var bend := wrapf(s.a - s.was, -PI, PI); s.was = s.a; s.lean = lerpf(s.lean, clampf(bend * s.v * 3., -.16, .16), .12); s.shirt.a = 1. if s.bag and s.clip < 7 else 0. # leaning into a turn
		var flat := 0. if s.down <= 0. else smoothstep(5., 4.65, s.down) * smoothstep(1.1, 1.8, s.down)
		M.set_instance_transform(j, Transform3D((Basis(Vector3.UP, s.a + PI / 2) * Basis(Vector3.BACK, -s.lean) * Basis(Vector3.RIGHT, -PI / 2. * flat)).scaled(Vector3.ONE * s.size), Vector3(s.p.x, s.z + .13 * flat, -s.p.y))); M.set_instance_color(j, s.shirt); M.set_instance_custom_data(j, Color(row, two, part, s.bright))
	for r in riders:
		var m: float = Vector2(r[1].origin.x, -r[1].origin.z).distance_to(eye); if m > reach: continue
		var i: int = r[0] * 2 + int(m > lim); if n[i] >= 24: continue
		var c: Array = info[r[0]][r[2]]; var M: MultiMesh = draw[r[0]][i % 2]; M.set_instance_transform(n[i], r[1]); M.set_instance_color(n[i], Color(r[4], 0.)); M.set_instance_custom_data(n[i], Color(c[0] + fmod(r[3] / c[2], 1.) * c[1], c[0], 0., .95)); n[i] += 1
	for i in 10: draw[i >> 1][i % 2].visible_instance_count = n[i]

func shove(p: Vector2) -> Vector2: # the player cannot walk through people
	for s in folk: if s.far < 2. and s.job < 2: var e := p - s.p; var m := e.length(); if m < .55 and m > .01: p += e / m * (.55 - m) * .7; if s.job == 0: s.p -= e / m * (.55 - m) * .3
	for s in guests: var e := p - s.p; var m := e.length(); if s.far < 2. and s.clip < 7 and m < .5 and m > .01: p += e / m * (.5 - m) * .5
	return p
func greet(): # people nearby wave back
	var n := 0
	for s in folk: if s.far < 11. and s.job < 2 and s.hello <= 0. and n < 3: n += 1; change(s, 9); s.t = -.25 * n; s.hello = 1.7 + .25 * n
