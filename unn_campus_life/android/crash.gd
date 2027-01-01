class_name Crash extends RefCounted
# What happens when vehicles meet: they push, turn and pass the blow on to the next one, metal bends where it was hit, glass flies, engines smoke.
# Works on the player's vehicle (game.drive), parked ones (Dictionary) and moving ones (Traffic.Ride). A friend's vehicle only gives way on the friend's own phone.
const HEAVY := {keke = .45, sedan = 1., suv = 1.35, bus = 2.1, bike = .1}
var g: Node; var sliding := [] # vehicles that were pushed. Each keeps [speed, turning] in "loose"

func _init(game: Node): g = game
static func corners(p: Vector2, a: float, l: float, w: float) -> PackedVector2Array: var c := Vector2.from_angle(a); var s := c.orthogonal(); return PackedVector2Array([p + c * l + s * w, p + c * l - s * w, p - c * l - s * w, p - c * l + s * w])
# two boxes on the ground: [] or [way from A to B, how deep, where]
static func meet(ap: Vector2, aa: float, al: float, aw: float, bp: Vector2, ba: float, bl: float, bw: float) -> Array:
	if ap.distance_squared_to(bp) > (al + bl + 1.) * (al + bl + 1.): return []
	var A := corners(ap, aa, al, aw); var B := corners(bp, ba, bl, bw); var best := 1e9; var n := Vector2.ZERO
	for x in [Vector2.from_angle(aa), Vector2.from_angle(aa + PI / 2.), Vector2.from_angle(ba), Vector2.from_angle(ba + PI / 2.)]:
		var a0 := 1e9; var a1 := -1e9; var b0 := 1e9; var b1 := -1e9
		for q in A: var t: float = q.dot(x); a0 = minf(a0, t); a1 = maxf(a1, t)
		for q in B: var t: float = q.dot(x); b0 = minf(b0, t); b1 = maxf(b1, t)
		var o := minf(a1, b1) - maxf(a0, b0); if o <= 0.: return []
		if o < best: best = o; n = x if (bp - ap).dot(x) > 0. else -x
	var at := Vector2.ZERO; var k := 0
	for q in A: var e := (q - bp).rotated(-ba).abs(); if e.x < bl + .05 and e.y < bw + .05: at += q; k += 1
	for q in B: var e := (q - ap).rotated(-aa).abs(); if e.x < al + .05 and e.y < aw + .05: at += q; k += 1
	return [n, best, at / k if k else ap.lerp(bp, al / (al + bl))]

func kick(o, dv: Vector2, turn: float):
	if o.loose == null: o.loose = [Vector2.ZERO, 0.]; sliding.append(o)
	o.loose[0] += dv; o.loose[1] = clampf(o.loose[1] + turn, -3.2, 3.2)
func speed_of(o) -> Vector2:
	if o.loose != null: return o.loose[0]
	return Vector2.from_angle(o.a) * o.v if not o is Dictionary else Vector2.ZERO

# the player's vehicle against everything near. Called after it has moved. Returns true when something was hit
func mine(d: Dictionary, box: Array) -> bool:
	var o: Dictionary = d.o; var hit := false
	for q in box:
		if q is Dictionary and q.gone: continue
		if absf(q.z - d.z) > 2.2: continue
		var m := meet(g.pos, d.a, o.hl, o.hw, q.p, q.a, q.hl, q.hw); if m.is_empty(): continue
		hit = true; var n: Vector2 = m[0]; var c := Vector2.from_angle(d.a); var my: Vector2 = c * d.v + d.slip; var close: float = (my - speed_of(q)).dot(n); var a: float = HEAVY[o.type]; var b: float = HEAVY[q.type]; var stiff: bool = q is Net.Friend
		var give := 0. if stiff else a / (a + b); g.pos -= n * m[1] * (1. - give * .75); if not stiff: q.p += n * m[1] * give * .75; if q is Dictionary: g.settle(q)
		if not stiff and q.loose == null: kick(q, speed_of(q), 0.)
		if close <= .15: continue
		var J := close * 1.18 / (1. / a + (0. if stiff else 1. / b)); var change := -n * J / a; d.v += change.dot(c); d.slip += (change - c * change.dot(c)) * .8
		var arm: Vector2 = m[2] - g.pos; d.w = clampf(d.w + arm.cross(change) * .22, -2.4, 2.4)
		if not stiff: kick(q, n * J / b, (m[2] - q.p).cross(n * J / b) * .32); stun(q, close)
		rock(d, change); if q is Dictionary: q.tip = clampf(q.get("tip", 0.) + (n * J / b).rotated(-q.a).y * .03, -.3, .3)
		if off_bike(d, n * -close, close): return true
		blow(q, m[2], n, close, d)
	return hit
func rock(d: Dictionary, change: Vector2): # the body on its springs
	var e := change.rotated(-d.a); d.sway[1] += clampf(e.y * .16, -1.3, 1.3); d.sway[3] += clampf(e.x * .11, -1.1, 1.1); d.sway[5] += clampf(change.length() * .06, 0., .8)
func off_bike(d: Dictionary, back: Vector2, close: float) -> bool: # a hard knock throws the rider over the handlebar
	if d.o.type != "bike" or close < 5.: return false
	var v: Vector2 = Vector2.from_angle(d.a) * maxf(3., close * .7); g.leave(); g.moves.knock(v); return true
func blow(q, at: Vector2, n: Vector2, close: float, d): # looks and sound
	if close < 1.6: return
	var hard := clampf((close - 1.) / 15., .04, 1.); dent(q, at, hard)
	if d and d.hit <= 0.: dent(d.o, at, hard, d); d.hit = .28
	g.fx.burst(at, (d.z if d else q.z) + .1, n, hard, Color.hex((int(q.get("c") if q is Dictionary else 0xcccccc) << 8) | 255)); if hard > .12: g.people.gawk(at, hard)
func wall(d: Dictionary, close: float, away: Vector2): # the player's vehicle against a wall, a post or a tree
	if close < 2.5 or d.hit > 0.: return
	var at: Vector2 = g.pos - away.normalized() * minf(d.o.hl, maxf(d.o.hw, absf(away.normalized().dot(Vector2.from_angle(d.a))) * d.o.hl)); var hard := clampf((close - 1.5) / 15., .04, 1.); dent(d.o, at, hard, d); d.hit = .35; rock(d, away.normalized() * close); g.fx.burst(at, d.z + .1, away, hard, Color(.7, .68, .62)); if hard > .15: g.people.gawk(at, hard)
func stun(q, close: float): if q is Traffic.Ride: q.stun = maxf(q.stun, 3. + close * .8)

# bends the metal. Vehicles share their paint until they are damaged, then each gets its own
func dent(o, at: Vector2, hard: float, d = null):
	if o is Net.Friend: return
	var e: Vector2 = (at - (g.pos if d else o.p)).rotated(-(d.a if d else o.a)); var p := Vector3(clampf(e.x, -o.hl, o.hl), .5, -clampf(e.y, -o.hw, o.hw)); var l: Array = o.dents; var deep := .07 + hard * .3; var best := -1
	for i in l.size(): if Vector3(l[i].x, l[i].y, l[i].z).distance_to(p) < .55: best = i
	if best >= 0: l[best].w = minf(.42, l[best].w + deep * .5)
	elif l.size() < 4: l.append(Vector4(p.x, p.y, p.z, deep))
	else: var i := randi() % 4; l[i].w = minf(.42, l[i].w + deep * .3)
	if o.type == "bike": return
	var was: float = o.hurt; o.hurt += hard; if hard > .3: g.fx.lose(at, (d.z if d else o.z), Vector2.from_angle(d.a if d else o.a), hard, o)
	show(o, d)
	if was < .9 and o.hurt >= .9: g.fx.smoke.append([o, 45., 0.])
func show(o, d = null):
	if o.dents.is_empty(): return
	if o.mat == null: o.mat = (o.near.material_override if o is Dictionary else o.body.body.material_override).duplicate()
	for i in o.dents.size(): o.mat.set_shader_parameter("dent%d" % i, o.dents[i])
	if o is Dictionary: o.near.material_override = o.mat; o.far.material_override = o.mat
	else: o.body.body.material_override = o.mat; o.far.material_override = o.mat
	if d: dress(d.car, o.mat)
static func dress(car: Dictionary, m: Material):
	car.body.material_override = m; if car.door: car.door.get_child(0).material_override = m
	for w in car.wheels: w[1].get_child(0).material_override = m

# everything that was pushed slides on, turns, and hits the next one
func step(dt: float):
	for i in range(sliding.size() - 1, -1, -1):
		var o = sliding[i]; if o.gone: o.loose = null; sliding.remove_at(i); continue
		var l: Array = o.loose
		var c := Vector2.from_angle(o.a); var along: float = l[0].dot(c); var side: Vector2 = l[0] - c * along; along = move_toward(along, 0., dt * 4.5); side = side.move_toward(Vector2.ZERO, dt * 8.5); l[0] = c * along + side; l[1] = move_toward(l[1], 0., dt * 3.4)
		var was: Vector2 = o.p; o.p += l[0] * dt; o.a = wrapf(o.a + l[1] * dt, -PI, PI); var R: float = o.hw; var E: float = o.hl - R
		for e in [E, 0., -E]:
			var h: Vector2 = o.p + Vector2.from_angle(o.a) * e; var m: Vector2 = g.campus.push(h, R, []) - h
			if m.length() > .004: o.p += m; var into: float = -l[0].dot(m.normalized()); if into > 0.: l[0] += m.normalized() * into * 1.15; if into > 3.: blow(o, h - m.normalized() * R, m.normalized(), into, null)
		for q in g.near_rides():
			if is_same(q, o) or q.gone or q is Net.Friend: continue
			var m := meet(o.p, o.a, o.hl, o.hw, q.p, q.a, q.hl, q.hw); if m.is_empty(): continue
			var n: Vector2 = m[0]; var a: float = HEAVY[o.type]; var b: float = HEAVY[q.type]; o.p -= n * m[1] * b / (a + b); q.p += n * m[1] * a / (a + b); var close: float = (l[0] - speed_of(q)).dot(n)
			if close > .1: var J: float = close * 1.15 / (1. / a + 1. / b); l[0] -= n * J / a; if q.loose == null: kick(q, speed_of(q), 0.)
			if close > .1: var J: float = close * 1.15 / (1. / a + 1. / b); kick(q, n * J / b, (m[2] - q.p).cross(n * J / b) * .3); stun(q, close); blow(q, m[2], n, close, null)
			if q is Dictionary: g.settle(q)
		if o.p.distance_to(was) > 1.5: o.p = was
		o.z = g.campus.floor_at(o.p.x, o.p.y); if o is Dictionary: o.tip = lerpf(o.get("tip", 0.), 0., minf(1., dt * 5.)); var f: Vector2 = Vector2.from_angle(o.a) * o.hl * .6; o.pitch = atan2(g.campus.floor_at(o.p.x + f.x, o.p.y + f.y) - g.campus.floor_at(o.p.x - f.x, o.p.y - f.y), o.hl * 1.2); o.z = (g.campus.floor_at(o.p.x + f.x, o.p.y + f.y) + g.campus.floor_at(o.p.x - f.x, o.p.y - f.y)) / 2.; g.settle(o)
		else: o.v = l[0].dot(Vector2.from_angle(o.a))
		if l[0].length() < .05 and absf(l[1]) < .05: o.loose = null; sliding.remove_at(i); g.around_at = Vector2(1e9, 0)
func reset(): # travelling: what moves is forgotten, dents stay
	for o in sliding: o.loose = null
	sliding.clear()
