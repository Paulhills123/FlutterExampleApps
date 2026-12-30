class_name Moves extends RefCounted
# What the player can do besides walking: crouch, jump, leap, vault low walls and hedges, climb ledges, roll, sit, dance, wave, use the phone.
const LIST := [["Sit down", "ground"], ["Wave", "wave"], ["Phone", "phone"], ["Talk", "talk"], ["Dance", "dance"], ["Dance 2", "dance2"], ["Roll", "roll"]]
var g: Node; var man: Student
var duck := false; var rest := "" # rest: bench, ground, dance or dance2, until the player moves
var act := {} # a movement that carries the body along: {n, t, T, a, b, za, zb, up, turn}
var hand := "" # phone or talk, also while walking
var wind := 1.; var tired := false # breath for running
var tilt := 0.; var lift := 0.; var limp := 0.; var safe := 0. # lying on the back: 0 to 1
var bench := -1; var seat := Vector2.ZERO

func _init(game: Node): g = game; man = g.man
func idle() -> bool: return act.is_empty() and rest == ""
func clear(): # after getting into a car or travelling
	duck = false; rest = ""; act = {}; hand = ""; bench = -1; tilt = 0.; lift = 0.; limp = 0.; man.stop(); man.stop(true)

func crouch():
	if not act.is_empty() or g.air: return
	if rest != "": get_up(); return
	if g.vel.length() > 2.2: roll()
	else: duck = not duck
func roll():
	if not idle() or g.air: return
	duck = false; act = {n = "roll", t = 0., T = 1.15, dir = g.vel.normalized() if g.vel.length() > .5 else Vector2.from_angle(g.face), v = 3.}; man.play("roll", 1.15)

func jump():
	if not act.is_empty() or g.air: return
	if rest != "": get_up(); return
	if duck: duck = false; return
	var dir: Vector2 = Vector2.from_angle(g.face); var sp: float = g.vel.length()
	var o := ahead(dir); if not o.is_empty(): act = o; g.vel = dir * (sp if sp > 2. else 0.); man.play(o.n, o.T); return
	g.air = true; g.vz = 4.9 if sp > 2.5 else 4.5; man.play("leap" if sp > 2.5 else "jump", .95, false, false, .12)

# running into something low: over it without asking
func over():
	var dir := Vector2.from_angle(g.yaw - atan2(g.hud.stick.x, g.hud.stick.y)); g.vel = dir * 5.; var o := ahead(dir); if o.is_empty(): return
	if o.n == "climb" and o.up == 0.: return
	act = o; g.face = dir.angle(); man.play(o.n, o.T)

# hit by a vehicle, or thrown off the bicycle: through the air, down, and after a moment up again. Nobody is hurt for long here
func knock(v: Vector2):
	if act.get("n") == "knock": return
	if rest != "" or not act.is_empty(): man.stop()
	rest = ""; duck = false; hand = ""; bench = -1; var hard := clampf(v.length() / 12., .15, 1.); act = {n = "knock", t = 0., T = 3.5 + hard, dir = v.normalized(), hard = hard, v = v.length()}; g.vz = 1.6 + hard * 3.2; g.air = false; g.face = (-v).angle(); g.fx.shake = maxf(g.fx.shake, .35 + hard * .5); g.fx.thud(hard); Input.vibrate_handheld(int(80 + hard * 200))
func struck(): # does a vehicle run into the player?
	safe -= .02; if safe > 0. or act.get("n") == "knock" or not g.traffic: return
	for r in g.traffic.close:
		if r.dist > 9. or r == g.traffic.mine: continue
		var v: Vector2 = g.crash.speed_of(r) if r is Traffic.Ride else Vector2.from_angle(r.a) * r.v; if v.length() < 2.6 or absf(r.z - g.z) > 1.4: continue
		var e: Vector2 = (g.pos - r.p).rotated(-r.a); if absf(e.x) > r.hl + .42 or absf(e.y) > r.hw + .36 or v.dot(g.pos - r.p) < 0.: continue
		knock(v * .8); if r is Traffic.Ride: r.stun = maxf(r.stun, 5.); r.v = 0.
		g.people.gawk(g.pos, .5); return
func fall(dt: float):
	var q: float = act.t - .1; var ground: float = g.campus.floor_at(g.pos.x, g.pos.y); var h: float = maxf(0., g.z - ground)
	if act.v > .05: var was: Vector2 = g.pos; g.pos = g.campus.push(g.pos + act.dir * act.v * dt, .42, g.near_rides()); if g.campus.floor_at(g.pos.x, g.pos.y) > g.z + .95: g.pos = was
	g.vz -= 12. * dt; g.z += g.vz * dt; ground = g.campus.floor_at(g.pos.x, g.pos.y)
	if g.z <= ground:
		if g.vz < -2.: g.life.puff(g.pos, ground, .9, .3); g.vz *= -.22
		else: g.vz = 0.
	if g.z <= ground: g.z = ground; act.v = move_toward(act.v, 0., dt * (9. + act.v))
	var up: float = act.T - 1.7; tilt = smoothstep(0., .38, q) if q < up else 1. - smoothstep(up, up + .75, q); limp = smoothstep(0., .2, q) * (1. - smoothstep(up, up + .7, q)); lift = .13 * tilt; g.vel = Vector2.ZERO
	if q > up and not act.has("rise"): act.rise = true; man.play("ground", 0., true)
	if q > up + .95 and act.has("rise") and not act.has("on"): act.on = true; man.stop()
	if act.t >= act.T: act = {}; tilt = 0.; lift = 0.; limp = 0.; safe = 1.; g.pos = g.campus.push(g.pos, .42, g.near_rides())
func lie() -> Basis: return Basis(Vector3.BACK, tilt * PI / 2.) # on the back, feet forward
func pose(): if limp > .01: man.limp(limp, g.clock)

# is there something in front that can be crossed or climbed?
func ahead(dir: Vector2) -> Dictionary:
	if g.indoors: return {}
	var c: Campus = g.campus; var p: Vector2 = g.pos; var z: float = g.z; var sp: float = g.vel.length()
	for i in 5: # a ledge, such as a stadium step
		var q := p + dir * (.35 + i * .2); var h := c.floor_at(q.x, q.y); if h - z > .95 and h - z < 2.3 and not c.inside(q.x, q.y): return {n = "climb", t = 0., T = 1.9, a = p, b = q + dir * .35, za = z, zb = h, up = 0.}
	var w := c.hurdle(p, dir, 1.1 + sp * .12); if w.is_empty() or w.h > 1.95: return {}
	var boxes: Array = g.near_rides()
	var best := {}
	for i in 12: # the first free place behind it. If the other face of a thick hedge follows, one further on is better
		var q: Vector2 = p + dir * (w.d + .55 + i * .25); if c.inside(q.x, q.y): break
		if not c.only_low(p, q) or c.push(q, .4, boxes).distance_to(q) > .02: continue
		var h := c.floor_at(q.x, q.y); if h - z > .9: break
		var far := p.distance_to(q); var o := {n = "vault", t = 0., T = clampf(far / maxf(sp, 2.6), .8, 1.05), a = p, b = q, za = z, zb = maxf(h, z - 1.), up = w.h} if w.h < 1.2 else {n = "climb", t = 0., T = 2., a = p, b = q, za = z, zb = h, up = w.h}
		var next := c.hurdle(q, dir, 1.2); if next.is_empty() or next.h > 1.95: return o
		if best.is_empty(): best = o
	return best

# carries the body through the movement. Returns false when nothing is going on
func step(dt: float) -> bool:
	if act.is_empty(): return false
	act.t += dt; var f := minf(1., act.t / act.T)
	if act.n == "knock": fall(dt); return true
	if act.has("v"): # rolling, or knees giving way after a fall: along the ground, walls still stop the body
		var go: Vector2 = act.dir * act.v * dt * (1. - .6 * f); var was: Vector2 = g.pos; for i in 2: g.pos += go / 2.; g.pos = g.campus.push(g.pos, .42, g.near_rides())
		if g.campus.floor_at(g.pos.x, g.pos.y) > g.z + .95: g.pos = was
		g.z += (g.campus.floor_at(g.pos.x, g.pos.y) - g.z) * minf(1., dt * 14.); g.vel = act.dir * act.v * (1. - .6 * f)
	elif act.n == "climb": # hands up, pull, then forward over the edge
		var r := smoothstep(.18, .72, f); g.pos = act.a.lerp(act.b, smoothstep(.55, 1., f) * .85 + .15 * smoothstep(0., .2, f)); var top: float = act.za + act.up if act.up > 0. else act.zb
		g.z = lerpf(act.za, top, r) if act.up == 0. or f < .8 else lerpf(top, maxf(act.zb, top - .6), smoothstep(.8, 1., f))
	elif act.n == "vault":
		g.pos = act.a.lerp(act.b, f); g.z = lerpf(act.za, act.zb, smoothstep(.5, 1., f)) + maxf(0., act.up + .04 - maxf(0., act.zb - act.za) * f) * smoothstep(.02, .38, f) * (1. - smoothstep(.62, 1., f))
	else: g.pos = act.a.lerp(act.b, smoothstep(0., .3, f)); g.face = lerp_angle(act.fa, act.fb, smoothstep(0., .3, f)); g.z = act.za # sitting down, standing up
	if f >= 1.: finish()
	return true
func finish():
	var n: String = act.n; var from := act; act = {}
	match n:
		"sitdown": rest = "bench"; man.play("seated", 0., true)
		"standup": var d := Vector2.from_angle(g.face); g.pos += d * .42; var p: Vector2 = g.campus.push(g.pos, .42, g.near_rides()); g.pos = p; g.z = g.campus.floor_at(p.x, p.y); bench = -1; man.stop(false, Vector3(0, 0, .42)); g.vel = Vector2.ZERO
		_:
			man.stop(); if n == "climb" and from.up > 0.: g.air = g.z - from.zb > .3; g.vz = 0.
			g.pos = g.campus.push(g.pos, .42, g.near_rides())

func landed(speed: float): # feet reach the ground
	if speed > 9.: man.play("roll", 1.15); act = {n = "roll", t = 0., T = 1.15, dir = g.vel.normalized() if g.vel.length() > .5 else Vector2.from_angle(g.face), v = clampf(g.vel.length(), 1.5, 4.)}
	elif speed > 6.3: man.play("land", .6); act = {n = "land", t = 0., T = .5, dir = g.vel.normalized(), v = g.vel.length() * .4}
	elif not man.full.is_empty() and man.full.c in [man.names.jump, man.names.leap]: man.full.t = maxf(man.full.t, man.anims[man.full.c].length * .82); man.stop()

# ---------- resting
func near_bench() -> int:
	var l: Array = g.campus.d.benches; var best := 1.7; var n := -1
	for i in l.size(): var q := Vector2(l[i][0], l[i][1]).distance_to(g.pos); if q < best: best = q; n = i
	return n
func sit_bench(i: int):
	var b: Array = g.campus.d.benches[i]; var side := Vector2.from_angle(b[3]); var mid := Vector2(b[0], b[1]); var s := 1. if (g.pos - mid).dot(side) > 0. else -1.; bench = i
	if g.people and g.people.taken.has(i * 2 + int(s > 0.)): s = -s
	if g.people and g.people.taken.has(i * 2 + int(s > 0.)): bench = -1; return
	if b.size() > 4 and b[4] == 0. and g.people and (g.people.taken.has(i * 2) or g.people.taken.has(i * 2 + 1)): bench = -1; return
	duck = false; hand = ""; man.stop(true); g.vel = Vector2.ZERO; seat = mid + side * s * (.5 if b.size() < 5 else b[4]); act = {n = "sitdown", t = 0., T = 1.9, a = g.pos, b = seat, za = b[2] - .06, fa = g.face, fb = b[3] - PI / 2}; man.play("sitdown", 1.9)
func get_up():
	if rest == "bench": act = {n = "standup", t = 0., T = 1.2, a = g.pos, b = g.pos, za = g.z, fa = g.face, fb = g.face}; man.play("standup", 1.2)
	else: man.stop()
	rest = ""
func do(n: String): # from the Moves menu
	if not act.is_empty() or g.air or g.drive or g.mode == 2: return
	match n:
		"roll": roll()
		"wave": man.play("wave", 0., false, true); hand = ""; if g.people: g.people.greet()
		"phone", "talk":
			hand = "" if hand == n else n
			if hand == "": man.stop(true)
			else: man.play(n, 0., true, true)
		_:
			if n == "ground" and near_bench() >= 0: sit_bench(near_bench()); return
			if rest == "bench": return
			duck = false; rest = n; g.vel = Vector2.ZERO; man.play(n, 0., true)

func breathe(dt: float, running: bool, sp: float):
	if running and sp > 4.: wind -= dt / 14.
	else: wind += dt / (6. if sp < 1.6 else 12.)
	wind = clampf(wind, 0., 1.); if wind <= 0.: tired = true
	elif wind > .3: tired = false
