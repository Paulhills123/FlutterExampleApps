class_name Traffic extends Node3D
# Cars, jeeps, buses and kekes that drive on the mapped roads, keep to the right, slow down for bends and stop for people.
class Ride:
	var type := ""; var p := Vector2.ZERO; var a := 0.; var v := 0.; var z := 0.; var pit := 0.; var st := 0.; var hl := 2.; var hw := .9; var high := 1.5; var gone := false; var moving := true
	var edge := 0; var to := 0; var then := 0; var cruise := 8.; var wait := 0.; var ghost := 0.; var body: Dictionary; var far: MeshInstance3D; var who := []; var honk := 0.; var dist := 0.; var spin := 0.
	var loose = null; var dents := []; var hurt := 0.; var mat = null; var stun := 0.; var dead := false; var c := 0xffffff
var g: Node; var campus: Campus; var net: Crowd
var rides: Array[Ride] = []; var close := [] # close: everything that moves near the player, also the player's own car
var ok := PackedByteArray(); var shed := {}; var want := 0; var fresh := true; var tick := 0; var rng := RandomNumberGenerator.new(); var ears := []; var mine := Ride.new(); var horn: AudioStreamPlayer3D

func _init(game: Node, crowd: Crowd):
	g = game; campus = g.campus; net = crowd; rng.randomize(); var E := net.E; var n := E.size() / 6; ok.resize(n)
	for k in n: ok[k] = int(E[k * 6 + 5])
	# leave out dead ends, where a driver could not turn round. Roads that run off the map stay.
	var again := true
	while again:
		again = false
		for k in n: if ok[k]: for j in 2: if ok[k] and not border(net.P[int(E[k * 6 + j])]) and count(int(E[k * 6 + j])) < 2: ok[k] = 0; again = true
	for i in 2: var a := AudioStreamPlayer3D.new(); a.stream = load("res://sound/engine.wav"); a.unit_size = 5.; a.max_distance = 55.; a.volume_db = -14.; add_child(a); ears.append(a)
	horn = AudioStreamPlayer3D.new(); horn.stream = load("res://sound/horn.wav"); horn.unit_size = 8.; horn.max_distance = 80.; horn.volume_db = -8.; add_child(horn); mine.moving = false
func border(p: Vector2) -> bool: return p.x < campus.gx0 + 70. or p.x > campus.gx0 + 2815. or p.y > campus.gy0 - 70. or p.y < campus.gy0 - 2170.
func count(i: int) -> int:
	var c := 0; for k in net.links[i]: c += ok[k]
	return c
func ends(k: int, to: int) -> Array: var E := net.E; var a := int(E[k * 6]); var b := int(E[k * 6 + 1]); return [net.P[a if b == to else b], net.P[to]]
func allowed(k: int, to: int) -> bool: return ok[k] == 1 and (net.E[k * 6 + 4] == 0. or int(net.E[k * 6 + 1]) == to)
func off(k: int) -> float: return 0. if net.E[k * 6 + 4] == 1. else net.E[k * 6 + 2] * .25 + .1
func choose(k: int, at: int) -> int: # the next road at a crossing, more often straight on
	var e := ends(k, at); var d: Vector2 = (e[1] - e[0]).normalized(); var best := -1; var bs := -1.
	for n in net.links[at]:
		if n == k: continue
		var to := int(net.E[n * 6]) if int(net.E[n * 6 + 1]) == at else int(net.E[n * 6 + 1]); if not allowed(n, to): continue
		var turn: float = (net.P[to] - e[1]).normalized().dot(d); if turn < -.6: continue
		var s := rng.randf() + turn * .35 + (.15 if net.E[n * 6 + 3] == 0. else 0.); if s > bs: bs = s; best = n
	return best

func reset():
	for r in rides: store(r)
	rides.clear(); fresh = true
func store(r: Ride):
	r.body.g.visible = false; r.far.visible = false; if not shed.has(r.type): shed[r.type] = []
	shed[r.type].append([r.body, r.far])
func add_one():
	var l := net.edges_near(g.pos, 4 if g.level > 1 else 3).filter(func(k): return ok[k] == 1); if l.is_empty(): return
	for tries in 8:
		var k: int = l[rng.randi() % l.size()]; if net.E[k * 6 + 3] == 1. and rng.randf() < .6: continue
		var to := int(net.E[k * 6 + 1 - int(net.E[k * 6 + 4] == 0. and rng.randf() < .5)]); var e := ends(k, to); var d: Vector2 = (e[1] - e[0]).normalized(); var p: Vector2 = e[0].lerp(e[1], rng.randf()) + Vector2(d.y, -d.x) * off(k); var q := p.distance_to(g.pos)
		if q > 185. or q < (18. if fresh else 60.) or (not fresh and q < 115. and net.seen(p)): continue
		var busy := false; for r in rides: if r.p.distance_squared_to(p) < 196.: busy = true
		for o in g.parked: if not o.gone and o.p.distance_squared_to(p) < 9.: busy = true
		if busy: continue
		var then := choose(k, to); if then < 0 and not border(net.P[to]): continue
		var r := Ride.new(); var u := rng.randf(); r.type = "keke" if u < .42 else "sedan" if u < .72 else "suv" if u < .84 else "bus"; var like: Array = g.parked.filter(func(o): return o.type == r.type); var c: int = like[rng.randi() % like.size()].c if like else 0xffffff; if r.type == "suv" and rng.randf() < .3: c = 0x1f87a0 # the university's electric car is this colour
		var i: Dictionary = g.rides[r.type]; r.hl = i.long / 2.; r.hw = i.wide / 2.; r.high = i.high; r.p = p; r.a = d.angle(); r.edge = k; r.to = to; r.then = then; r.cruise = {keke = 6., sedan = 8.5, suv = 8.5, bus = 7.}[r.type] * rng.randf_range(.85, 1.1); r.v = r.cruise * .7; r.z = campus.floor_at(p.x, p.y)
		if shed.get(r.type, []).size() > 0: var s: Array = shed[r.type].pop_back(); r.body = s[0]; r.far = s[1]
		else:
			r.body = g.car(r.type, c); add_child(r.body.g); r.body.body.visibility_range_end = 34.; for w in r.body.wheels: var m: MeshInstance3D = w[1].get_child(0); m.visibility_range_end = 34.; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			r.far = MeshInstance3D.new(); r.far.mesh = i.far_mesh; r.far.visibility_range_begin = 34.; r.far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(r.far)
		var m: Material = g.paint(r.type, c, true); r.body.body.material_override = m; r.far.material_override = m; for w in r.body.wheels: w[1].get_child(0).material_override = m
		r.c = c; r.body.g.visible = true; r.far.visible = true
		if i.open: r.who = [[rng.randi() % 3, 10, i.seat, tint()]]; for s in [-.27, .27]: if rng.randf() < .5: r.who.append([rng.randi() % 5, 7, [-.62, s, .72], tint()])
		rides.append(r); return
func tint() -> Color: return Color.hex((Crowd.SHIRTS[rng.randi() % Crowd.SHIRTS.size()] << 8) | 255)

func step(dt: float):
	tick += 1; var full: int = roundi(want * sqrt(g.weather.busy())); if fresh: for i in full * 2: if rides.size() < full: add_one()
	fresh = false
	if rides.size() < full and tick % 15 == 0: add_one()
	close.clear(); net.riders.clear(); var own = g.drive
	if own: mine.p = g.pos; mine.a = own.a; mine.v = own.v; mine.type = own.o.type; mine.z = own.z; mine.hl = own.o.hl; mine.hw = own.o.hw; mine.dist = 0.; close.append(mine)
	for r in rides: r.dist = r.p.distance_to(g.pos); if r.dist < 95.: close.append(r)
	for f in g.net.cars(): if f.dist < 95.: close.append(f)
	var drop := false
	for r in rides:
		if r.dist > 215. or (r.dist > 130. and not net.seen(r.p) and tick % 30 == 0) or r.then == -2: r.then = -2; drop = true; continue
		if r.loose == null and r.stun <= 0. and not r.dead: drive(r, dt, own)
		else: # after a crash: lights blink, then the driver goes on, if the car still can
			if r.loose == null: r.v = 0.; r.stun -= dt; r.dead = r.dead or r.hurt > 1.5
			var on := 1. if fmod(g.clock, .9) < .45 else 0.; if r.mat: r.mat.set_shader_parameter("hazard", on if r.stun > 0. or r.dead else 0.)
			if r.dead and r.loose == null and r.dist > 60. and not net.seen(r.p): r.then = -2; drop = true
		place(r, dt)
	if drop: for r in rides: if r.then == -2: store(r)
	if drop: rides = rides.filter(func(r): return r.then != -2)
	close.sort_custom(func(a, b): return a.dist < b.dist); var j := 0
	for r in close:
		if r == mine or j > 1: continue
		if r.dist < 50.: var a: AudioStreamPlayer3D = ears[j]; a.position = Vector3(r.p.x, r.z + .7, -r.p.y); a.pitch_scale = .75 + r.v * .07 + (.35 if r.type == "keke" else 0.); if not a.playing: a.play()
		elif ears[j].playing: ears[j].stop()
		j += 1
	while j < 2:
		if ears[j].playing: ears[j].stop()
		j += 1

func drive(r: Ride, dt: float, own):
	var e := ends(r.edge, r.to); var d: Vector2 = e[1] - e[0]; var L := d.length(); d /= maxf(L, .01); var s: float = (r.p - e[0]).dot(d); var look := 3.2 + r.v * .45; var right := Vector2(d.y, -d.x); var goal: Vector2; var v := r.cruise * (.72 if net.E[r.edge * 6 + 3] == 1. else 1.)
	if s > L - .6 or (s > L - 2.5 and r.then >= 0 and L < 4.):
		if r.then < 0: r.then = -2; return
		var at := r.to; r.edge = r.then; r.to = int(net.E[r.edge * 6]) if int(net.E[r.edge * 6 + 1]) == at else int(net.E[r.edge * 6 + 1]); r.then = choose(r.edge, r.to); if r.then < 0 and not border(net.P[r.to]): r.then = -1
		return
	if s + look <= L or r.then < 0: goal = e[0] + d * (s + look) + right * off(r.edge)
	else:
		var n := int(net.E[r.then * 6]) if int(net.E[r.then * 6 + 1]) == r.to else int(net.E[r.then * 6 + 1]); var d2: Vector2 = (net.P[n] - e[1]).normalized(); goal = e[1] + d2 * (s + look - L) + Vector2(d2.y, -d2.x) * off(r.then)
	if r.then >= 0: # slow down before a bend
		var n := int(net.E[r.then * 6]) if int(net.E[r.then * 6 + 1]) == r.to else int(net.E[r.then * 6 + 1]); var bend := absf(d.angle_to(net.P[n] - e[1])); if bend > .25: var most := 2.4 + 5.5 * clampf(1. - bend / 1.5, 0., 1.); v = minf(v, sqrt(most * most + 4. * maxf(0., L - s - 2.)))
	var turn := wrapf((goal - r.p).angle() - r.a, -PI, PI); var base: float = g.rides[r.type].base; var st := clampf(atan(2. * base * sin(turn) / look), -.62, .62); r.st += (st - r.st) * minf(1., dt * 9.); v = minf(v, 9. - absf(r.st) * 10.)
	# anything in the way?
	r.ghost -= dt; var gap := 99.; var by := 0; var reach := r.hl + 3. + r.v * r.v / 5.
	if r.dist < 60. and not own and g.mode != 2: var q: Vector2 = (g.pos - r.p).rotated(-r.a); if q.x > 0. and q.x < reach and absf(q.y) < r.hw + .55: gap = q.x - r.hl - .4; by = 1
	for o in close: if o != r and (r.ghost <= 0. or o == mine): var q: Vector2 = (o.p - r.p).rotated(-r.a); var face := cos(o.a - r.a); var w: float = lerpf(o.hl, o.hw, absf(face)); if q.x > 0. and q.x - o.hl < reach and absf(q.y) < r.hw + w - (.45 if face < -.8 else .1): var m: float = q.x - r.hl - lerpf(o.hw, o.hl, absf(face)); if m < gap: gap = m; by = 2
	if r.dist < 60.: for o in net.folk: if absf(o.p.x - r.p.x) < 9. and absf(o.p.y - r.p.y) < 9.: var q := (o.p - r.p).rotated(-r.a); if q.x > 0. and q.x < reach and absf(q.y) < r.hw + .3: gap = minf(gap, q.x - r.hl - .4); by = 3 if by == 0 else by
	if by: v = minf(v, sqrt(maxf(0., 2. * 3. * (gap - 1.6))))
	if r.v < .4 and by:
		r.wait += dt; if r.wait > (6. if by == 2 else 4.) and by != 1: r.ghost = 4.; r.wait = 0.
		if by == 1 or (by == 2 and own): r.honk -= dt; if r.wait > 1.6 and r.honk < 0. and r.dist < 25.: r.honk = rng.randf_range(4., 8.); horn.position = Vector3(r.p.x, r.z + 1., -r.p.y); horn.pitch_scale = 1.25 if r.type == "keke" else rng.randf_range(.85, 1.); horn.play()
	else: r.wait = 0.
	r.v = move_toward(r.v, maxf(0., v), dt * (2.2 if v > r.v else 7.)); r.a += r.v / base * tan(r.st) * dt; r.p += Vector2.from_angle(r.a) * r.v * dt; r.spin += r.v * dt
	if r.p.distance_to(e[0] + d * clampf(s, 0., L)) > 9.: # lost: it stands still until nobody looks
		r.v = 0.; if net.seen(r.p) and r.dist < 90.: r.dead = true
		else: r.then = -2

func place(r: Ride, dt: float):
	var c := Vector2.from_angle(r.a); var l: float = g.rides[r.type].base / 2.
	if r.dist < 90. or tick % 3 == 0: var F := campus.floor_at(r.p.x + c.x * l, r.p.y + c.y * l); var B := campus.floor_at(r.p.x - c.x * l, r.p.y - c.y * l); var e := minf(1., dt * 12.); r.z += ((F + B) / 2. - r.z) * e; r.pit += (atan2(F - B, l * 2.) - r.pit) * e
	var t := Transform3D(Basis(Vector3.UP, r.a) * Basis(Vector3.BACK, r.pit), Vector3(r.p.x, r.z, -r.p.y)); r.far.transform = t; r.body.g.transform = t
	if r.dist < 45.: for w in r.body.wheels: w[1].rotation.z = -r.spin / w[3]; if w[2]: w[0].rotation.y = r.st
	r.body.body.material_override.set_shader_parameter("headlights", 1. if g.dim and not r.dead else 0.)
	for q in r.who: var h: float = net.info[q[0]][q[1]][4]; net.riders.append([q[0], t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(q[2][0], q[2][2] - h + .07, -q[2][1])), q[1], float(tick) / 40., q[3]])
