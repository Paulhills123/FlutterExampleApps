class_name Football extends Node3D
# Football on the stadium pitch: a match of seven against seven, five penalties, or just kicking the ball about.
# Places are metres from the middle of the pitch: x across, y along it. The player's team plays towards +y.
class Man:
	var s: Crowd.Someone; var turn := 0; var team := 0; var p := Vector2.ZERO; var v := Vector2.ZERO; var a := 0.; var home := Vector2.ZERO; var keeper := false; var me := false
	var think := 0.; var off := 0.; var dive := 0.; var side := 0.; var apart := Vector2.ZERO; var press := 0. # off: may not touch the ball for so long
const W := 27.; const L := 48.; const G := 9.8; const HALF := 120.; const TEAM := ["Green", "Gold"]; const LEVELS := [["Easy", .72, 1000], ["Normal", 1., 2000], ["Hard", 1.25, 3500]]
const PLACES := [[-.62, -.42], [-.62, .42], [-.12, -.7], [-.12, .7], [.42, -.15], [-.1, .05]] # along, across; the last is the player's own place
var g: Node; var C: Vector2; var mode := ""; var state := ""; var t := 0.; var clock := 0.; var half := 1; var goals := [0, 0]; var skill := 1.; var pay := 0; var mine := 0
var men: Array[Man] = []; var every: Array[Man] = []; var me := Man.new(); var fans := []; var fan_t := 0.; var rng := RandomNumberGenerator.new()
var p := Vector2.ZERO; var h := .11; var v := Vector2.ZERO; var vh := 0.; var owner_: Man = null; var last := 0; var give := -1; var give_t := 0.; var hold := -1.; var spin := Basis.IDENTITY
var ball: MeshInstance3D; var mark: MeshInstance3D; var sounds := {}; var swing := 9.; var shots := []; var aim_x := 0.; var checked := false; var kicked := 0.; var near := false; var cool := 0.

func _init(game: Node):
	g = game; C = Vector2(g.campus.d.sc[0], g.campus.d.sc[1]); rng.randomize(); me.me = true; visible = false
	ball = MeshInstance3D.new(); var m := SphereMesh.new(); m.radius = .125; m.height = .25; m.radial_segments = 20; m.rings = 10; ball.mesh = m; var s := ShaderMaterial.new(); s.shader = load("res://shaders/ball.gdshader"); ball.material_override = s; add_child(ball)
	mark = MeshInstance3D.new(); var r := TorusMesh.new(); r.inner_radius = .2; r.outer_radius = .27; r.rings = 20; r.ring_segments = 6; mark.mesh = r; var k := StandardMaterial3D.new(); k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; k.albedo_color = Color(1., .82, .2); mark.material_override = k; mark.rotation.x = PI / 2.; mark.visible = false; add_child(mark); nets()
	for n in ["kick", "whistle", "cheer"]: var a := AudioStreamPlayer.new(); a.stream = load("res://sound/%s.wav" % n); a.volume_db = {kick = -8., whistle = -17., cheer = -11.}[n]; add_child(a); sounds[n] = a
func nets(): # thin lines behind both goals
	var l := PackedVector3Array(); var line := func(a: Vector3, b: Vector3): for q in [a, b]: var w := C + Vector2(q.x, q.y); l.append(Vector3(w.x, g.campus.height(C.x, w.y) + q.z, -w.y))
	for e in [-1., 1.]:
		var y0: float = e * L; var y1: float = e * (L + 1.7); var y2: float = e * (L + .8)
		for i in 25: var x := -3.6 + i * .3; line.call(Vector3(x, y1, 0), Vector3(x, y2, 2.4)); line.call(Vector3(x, y2, 2.4), Vector3(x, y0, 2.42))
		for i in 9: var z := i * .3; var y := lerpf(y1, y2, z / 2.4); line.call(Vector3(-3.6, y, z), Vector3(3.6, y, z)); for x in [-3.6, 3.6]: line.call(Vector3(x, y, z), Vector3(x, y0, z))
		for i in 3: var y := lerpf(y0, y2, i / 3.); line.call(Vector3(-3.6, y, 2.4), Vector3(3.6, y, 2.4))
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = l; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, a); var o := MeshInstance3D.new(); o.mesh = m; var k := StandardMaterial3D.new(); k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; k.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; k.albedo_color = Color(.95, .95, .92, .5); o.material_override = k; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)

func on() -> bool: return mode != ""
func still() -> bool: return mode == "pens" # the player stands and aims
func here() -> bool: return not g.drive and not g.indoors and g.mode != 2 and absf(g.pos.x - C.x) < W + 12. and absf(g.pos.y - C.y) < L + 14.
func sound(n: String, low := 0.): var a: AudioStreamPlayer = sounds[n]; a.volume_db = {kick = -8., whistle = -17., cheer = -11.}[n] - low; a.play()
func say(s: String, secs := 2.5): g.hud.say_now(s, secs)
func dir(team: int) -> float: return 1. if team == 0 else -1.
func ground(q: Vector2) -> float: return g.campus.floor_at(C.x + q.x, C.y + q.y)

# ---------- beginning and end
func clear(): men.clear(); every.clear(); fans.clear(); owner_ = null; give = -1; hold = -1.; mark.visible = false; me.off = 0.
func place(q: Vector2, a: float): g.moves.clear(); g.pos = C + q; g.vel = Vector2.ZERO; g.z = ground(q); g.air = false; g.yaw = a; g.face = a; g.pitch = .24; g.looked = 9.; me.p = q
func add(team: int, home: Vector2, keeper := false) -> Man:
	var m := Man.new(); m.s = g.people.somebody(); m.s.bag = false; m.s.job = 1; m.team = team; m.keeper = keeper; m.home = home; var tint := Color(0x1a7a3cff if team == 0 else 0xe0a81eff) if not keeper else Color(0x2b4a9aff if team == 0 else 0xa82a2aff); m.s.shirt = tint; m.p = home_of(m, true); m.a = dir(team) * PI / 2.; m.turn = men.size() % 4; men.append(m); every = men.duplicate(); every.append(me); return m
func begin(what: String, lv := 1):
	stop(""); if not g.study.now.is_empty(): say("Finish or give up your task first"); return
	if g.study.energy < .12: say("You are too hungry to play. Eat something first."); return
	if g.drive: g.leave()
	mode = what; skill = LEVELS[lv][1]; pay = LEVELS[lv][2]; goals = [0, 0]; mine = 0; g.study.goal = {}; g.hud.let_go(); g.people.folk = g.people.folk.filter(func(s): return absf(s.p.x - C.x) > W + 1. or absf(s.p.y - C.y) > L + 3.)
	for i in [6, 8, 10, 12, 14, 16][clampi(g.level, 0, 5)]: # people watch from the side
		var s: Crowd.Someone = g.people.somebody(); s.job = 1; s.clip = [0, 3, 4, 4, 0, 5][i % 6]; s.p = C + (Vector2(-W - 2.6 - rng.randf() * 1.6, (i - 7) * 2.7 + rng.randf()) if what == "match" else Vector2(rng.randf_range(6., 14.) * (1. if i % 2 else -1.), L + rng.randf_range(1.6, 3.4))); s.a = 0. if what == "match" else -PI / 2.; s.z = g.campus.floor_at(s.p.x, s.p.y); fans.append(s)
	if what == "match":
		for k in 2: add(k, Vector2(-1, 0), true); for i in 6: if k == 1 or i < 5: add(k, Vector2(PLACES[i][0], PLACES[i][1]))
		half = 1; clock = HALF; place(Vector2(0, -1.5), PI / 2.); kickoff(0); say("You play for Green, towards the far goal", 2.2)
	else: add(1, Vector2(-1, 0), true); shots = []; next_shot(); say("Five penalties. Aim with the stick.\nHold Shoot for power, but not too long.", 4.5)
func stop(why := "You left the game"):
	if mode == "": return
	mode = ""; state = ""; clear(); g.hud.let_go(); p = Vector2.ZERO; v = Vector2.ZERO; vh = 0.; h = .11
	if why != "": say(why)
func kickoff(team: int): put_ball(Vector2.ZERO, team); state = "ready"; t = 2.2
func put_ball(q: Vector2, team: int): p = q; h = .11; v = Vector2.ZERO; vh = 0.; owner_ = null; give = team; give_t = 5.
func next_shot():
	state = "aim"; t = 0.; checked = false; aim_x = 0.; hold = -1.; put_ball(Vector2(0, L - 11.), 0); place(Vector2(-1., L - 13.2), PI / 2.); g.pitch = .12; var k := men[0]; k.p = Vector2(0, L - .4); k.v = Vector2.ZERO; k.dive = 0.; k.a = -PI / 2.
func over_():
	var a: int = goals[0]; var b: int = goals[1]; var s: Study = g.study; var won := a > b; var prize := (pay if won else pay / 3 if a == b else 0) + mine * 200; sound("whistle"); s.earn(prize); s.count("matches"); if won: s.count("wins")
	stop(""); say("%s  %d : %d%s" % ["Green wins!" if won else "A draw." if a == b else "Gold wins this time.", a, b, "\nYou earned " + Study.money(prize) if prize else ""], 6.)

# ---------- the ball
func kick(m: Man, to: Vector2, up: float):
	owner_ = null; v = to; vh = up; last = m.team; m.off = .45; give = -1; kicked = 0.; checked = false; p += to.normalized() * .25; h = maxf(h, .13); sound("kick", clampf(12. - to.length() * .5, 0., 10.) + clampf(m.p.distance_to(me.p) * .35, 0., 16.))
	if m.me: swing = 0.; g.face = to.angle(); g.looked = maxf(g.looked, 1.)
func lob(from: Vector2, to: Vector2, speed: float, top: float) -> float: var T := maxf(.05, from.distance_to(to) / speed); return (top - .11) / T + G * T / 2. # how fast upwards, to pass a point at a height
func fly(dt: float):
	var was := p; p += v * dt; h += vh * dt; vh -= G * dt
	if h <= .125:
		h = .125; if vh < -1.4: vh = -vh * .52; v *= .82
		else: vh = 0.
	v = v.move_toward(Vector2.ZERO, (.45 * v.length() + .35 if h < .14 else .05 * v.length()) * dt)
	for e in [-1., 1.]: # posts and bar
		var y: float = e * L; if (was.y - y) * (p.y - y) > 0. or absf(p.x) > 3.9: continue
		if absf(p.x) > 3.52 and h < 2.5 or h > 2.33 and h < 2.6: p = was; v = Vector2(v.x + rng.randf_range(-2., 2.), -v.y * .55); sound("kick", 2.); say("Off the post!", 1.5); return
		if absf(p.x) <= 3.52 and h <= 2.33 and absf(p.y) > absf(was.y) and state != "goal": scored(0 if e > 0. else 1); return
	if state == "goal" and absf(p.y) > L + 1.2: v = Vector2(v.x * .2, 0.); p.y = signf(p.y) * (L + 1.2)
func scored(team: int):
	state = "goal"; t = 5.; goals[team] += 1; v *= .35; var cheer := team == 0; sound("cheer" if cheer else "whistle", 0. if cheer else 4.); if cheer: sound("whistle")
	if last == 0 and team == 0 and me.off > 0. or team == 0 and by_me: mine += 1; say("GOAL! You scored!", 3.5)
	else: say("GOAL for %s!" % TEAM[team], 3.)
	fan_t = 4.; if cheer: for s in fans: g.people.change(s, [9, 17, 9, 18][rng.randi() % 4])
	for m in men: if m.team == team and not m.keeper: m.press = 4.
var by_me := false
func out():
	var a := 1 - last; sound("whistle", 8.)
	if absf(p.x) > W: put_ball(Vector2(signf(p.x) * (W - .3), clampf(p.y, -L + 2., L - 2.)), a); say("%s ball" % TEAM[a], 1.2)
	else:
		var e := signf(p.y); if (e > 0.) == (last == 0): put_ball(Vector2(signf(p.x) * 5., e * (L - 5.5)), a); say("Goal kick", 1.2)
		else: put_ball(Vector2(signf(p.x) * (W - .5), e * (L - .5)), a); say("Corner for %s" % TEAM[a], 1.4)

# ---------- the men
func home_of(m: Man, start := false) -> Vector2:
	var d := dir(m.team)
	if m.keeper: return Vector2(clampf(p.x * .16, -2.6, 2.6), -d * (L - (.5 if absf(p.y + d * L) < 26. else 3.)))
	var q := Vector2(m.home.y * W * .9, m.home.x * L * d); if start: q.y = -d * maxf(3., absf(q.y) * .7 if m.home.x < 0. else 4.); return q
	q.y += p.y * .5 + d * (9. if holds(m.team) else -5.); q.x = lerpf(q.x, p.x, .28); return Vector2(clampf(q.x, -W + 2., W - 2.), clampf(q.y, -L + 7., L - 7.))
func holds(team: int) -> bool: return owner_.team == team if owner_ else give == team if give >= 0 else last == team
func first(team: int) -> Man: # who goes for the ball
	var best: Man = null; var bd := 1e9; var q := p + v * .5
	for m in men: if m.team == team and m.off <= 0. and (not m.keeper or (p.distance_to(home_of(m)) < 9. and owner_ == null and give < 0 or give == team and absf(p.y) > L - 7. and absf(p.x) < 7.)): var d := m.p.distance_to(q); if d < bd: bd = d; best = m
	if team == 0 and me.p.distance_to(q) < minf(bd, 7.) - 1. and give != 0: return null # the player is nearer
	return best
func run(m: Man, to: Vector2, top: float, dt: float, look = null):
	var e := to - m.p; var d := e.length(); var want := e / maxf(d, .01) * minf(top, d * 2.2) if d > .15 else Vector2.ZERO
	if tick % 4 == m.turn: # keep a little apart
		m.apart = Vector2.ZERO; for o in men: if o != m and absf(o.p.x - m.p.x) < 1.2: var q := m.p - o.p; var k := q.length_squared(); if k < 1.3 and k > .001: m.apart += q / k * 1.3
	want += m.apart
	m.v = m.v.move_toward(want, dt * 11.); m.p += m.v * dt; var sp := m.v.length(); var to_a: float = m.v.angle() if sp > .6 and look == null else ((p if look == null else look) - m.p).angle(); m.a += clampf(wrapf(to_a - m.a, -PI, PI), -8. * dt, 8. * dt)
func open_(m: Man) -> float:
	var d := 99.; for o in every: if o.team != m.team: d = minf(d, o.p.distance_to(m.p))
	return d
func best_pass(m: Man, look = null) -> Man: # look: the player points somewhere
	var best: Man = null; var bs := -1e9
	for o in every:
		if o == m or o.team != m.team: continue
		var e: Vector2 = o.p - m.p; var d := e.length(); if d < 3. or d > 46.: continue
		var s := 0.
		if look != null: var k := absf(wrapf(e.angle() - look, -PI, PI)); s = -k * 12. - absf(d - 14.) * .12 + minf(open_(o), 6.) * .3 - (6. if o.keeper else 0.)
		else:
			s = e.y * dir(m.team) * .5 + minf(open_(o), 8.) * 1.3 - absf(d - 15.) * .25 + rng.randf() * 3. + (2.5 if o.me else 0.) - (14. if o.keeper else 0.)
			for q in men: if q.team != m.team and Geometry2D.get_closest_point_to_segment(q.p, m.p, o.p).distance_to(q.p) < 1.5: s -= 5.
		if s > bs: bs = s; best = o
	return best
func pass_to(m: Man, o: Man):
	var to := o.p + o.v * .6; var e := to - p; var d := e.length(); var sp := minf(4.5 + d * .52, 24.); if m.keeper or d > 27.: sp = minf(9. + d * .42, 24.); kick(m, e.normalized() * sp, lob(p, to, sp, .3)); return
	kick(m, e.normalized() * sp, .4)
func shoot(m: Man, x: float, power: float): # power 0..1. Too much goes over
	var to := Vector2(x, dir(m.team) * L); var far := p.distance_to(to); var sp := 15. + 12. * power; by_me = m.me; kick(m, (to - p).normalized() * sp, lob(p, to, sp * (1. - far * .003), .3 + 2.5 * power * power))
func decide(m: Man):
	var d := dir(m.team); var far := Vector2(m.p.x, m.p.y - d * L).length(); var r := open_(m); m.think = rng.randf_range(.25, .5)
	if m.keeper:
		if m.press > 1.1: var o := best_pass(m); if o: by_me = false; pass_to(m, o)
		return
	if give_t > 3.: pass
	if far < 24. and absf(m.p.x) < 18. and rng.randf() < (.85 if far < 13. else .45) * (1. if m.team else .8): var miss := far * .09 / skill if m.team else far * .1; shoot(m, clampf(rng.randf_range(-3.2, 3.2), -3.2, 3.2) + rng.randfn(0., miss), clampf(rng.randfn(.42, .2), .05, 1.)); return
	if (r < 2.4 and rng.randf() < .55) or (m.press > 2.2 and rng.randf() < .4): var o := best_pass(m); if o: by_me = false; pass_to(m, o)
func steer(m: Man, dt: float): # running with the ball
	var d := dir(m.team); var to := Vector2(m.p.x * .6, d * L); var way := (to - m.p).normalized()
	for o in every: if o.team != m.team: var q: Vector2 = m.p - o.p; var k := q.length(); if k < 4.5 and q.dot(way) < 1.: way += Vector2(signf(q.x) if absf(q.x) > .2 else 1., 0) * (4.5 - k) * .3
	run(m, m.p + way.normalized() * 6., 4.7 * lerpf(1., skill, .4) if m.team else 4.7, dt)
	if absf(m.p.x) > W - 1.: m.p.x = signf(m.p.x) * (W - 1.)

# ---------- the player
func looking() -> float: # where the stick points, or else the camera
	var s: Vector2 = g.hud.stick; return g.yaw - atan2(s.x, s.y) if s.length() > .25 else g.yaw
func press(k: String, now: bool): # the two buttons
	if k == "pass":
		if not now or mode != "match" or state not in ["play", "ready"]: return
		if owner_ == me or reach() and owner_ == null: var o := best_pass(me, looking()); if o: state = "play"; by_me = false; pass_to(me, o)
		elif owner_ and owner_.team == 0 and not owner_.keeper: by_me = false; pass_to(owner_, me)
		return
	if now:
		if mode == "pens" and state != "aim": return
		if mode == "match" and owner_ != null and owner_ != me: tackle(); return
		hold = 0.
	elif hold >= 0.:
		var w := clampf(hold / .9, .08, 1.); hold = -1.; if mode == "pens": pen(w); return
		if (mode == "" or state in ["play", "ready"]) and (owner_ == me or owner_ == null and reach()): strike(w)
func reach() -> bool: return me.p.distance_to(p) < (1.6 if mode == "match" else 2.) and h < 1.6
func strike(w: float):
	var a := looking(); var d := Vector2.from_angle(a); if state == "ready": state = "play"
	for e in ([1.] if mode == "match" else [1., -1.]):
		if d.y * e < .35 or absf(L - p.y * e) > 42.: continue
		var x: float = p.x + d.x / absf(d.y) * (L - p.y * e); if absf(x) > 14.: continue
		x = clampf(x, -3.3, 3.3) if absf(x) < 8. else x; x += rng.randfn(0., absf(L - p.y * e) * .022 + w * .25)
		var to := Vector2(x, e * L); var sp := 15. + 12. * w; by_me = true; kick(me, (to - p).normalized() * sp, lob(p, to, sp * (1. - p.distance_to(to) * .003), .3 + 2.5 * w * w)); return
	by_me = false; kick(me, d * (9. + 15. * w), 1.5 + 5. * w)
func tackle():
	if cool > 0. or owner_ == null or owner_.team == 0: return
	cool = .9; swing = 0.; if owner_.p.distance_to(me.p) > 2.2 or owner_.keeper: return
	if rng.randf() < .68 / lerpf(1., skill, .5): owner_.off = 1.1; owner_ = me; last = 0; sound("kick", 6.); say("Well won!", 1.)
func pen(w: float): # one penalty: the keeper guesses
	state = "fly"; t = 2.4; var k := men[0]; var x := aim_x + rng.randfn(0., .15 + .25 * w); shoot_pen(x, w); k.side = [signf(x), -signf(x), 0.][0 if rng.randf() < .4 * skill else 1 if rng.randf() < .6 else 2]; k.dive = .8
func shoot_pen(x: float, w: float): var to := Vector2(x, L); var sp := 14. + 11. * w; by_me = true; kick(me, (to - p).normalized() * sp, lob(p, to, sp, .3 + 2.45 * w * w))

# ---------- every moment
func step(dt: float):
	near = g.pos.distance_to(C) < 150. and not g.indoors; visible = near; swing += dt; cool -= dt
	if not near:
		if on(): stop("You left the pitch")
		return
	me.p = g.pos - C; me.v = g.vel; me.a = g.face; me.off = maxf(0., me.off - dt); kicked += dt
	if on() and (g.drive or g.mode == 2 or not g.study.now.is_empty() or absf(me.p.x) > W + 14. or absf(me.p.y) > L + 16.): stop("You left the pitch")
	if hold >= 0.: hold += dt; if hold > 1.4 and mode != "pens": press("kick", false)
	if mode == "match": match_step(dt)
	elif mode == "pens": pens_step(dt)
	else:
		if here() and reach() and kicked > .4 and h < .5: # the feet push the ball along
			var e := p - me.p; if e.length() < .55: v = (g.vel * 1.25 if g.vel.length() > .6 else e.normalized() * .8); p = me.p + e.normalized() * .56
		fly(dt); if state == "goal": state = ""; say("Goal!", 1.5)
		if absf(p.x) > W + 10. or absf(p.y) > L + 14.: p = Vector2.ZERO; v = Vector2.ZERO; vh = 0.; h = .11
	draw_all(dt)
func match_step(dt: float):
	t -= dt; for m in men: m.off = maxf(0., m.off - dt); m.press += dt if owner_ == m else 0.
	if state == "ready":
		if t < 0.: state = "play"; sound("whistle")
	elif state == "goal":
		if owner_ == null: fly(dt)
		if t < 0.: kickoff(1 if p.y > 0. else 0)
	elif state == "play":
		clock -= dt; give_t -= dt; if give_t < 0.: give = -1
		if clock <= 0. and (owner_ != null or h < .3):
			if half == 1: half = 2; clock = HALF; sound("whistle"); say("Half time  %d : %d" % goals, 3.); kickoff(1); return
			over_(); return
	if state == "play" or state == "ready" and give == 0:
		if owner_ != null: carry(dt)
		elif state == "play":
			fly(dt)
			if state == "play": catch_()
		if state == "play" and owner_ == null and (absf(p.x) > W + .15 or absf(p.y) > L + .15): out()
	tick += 1; chase[tick % 2] = first(tick % 2); var go := chase
	for m in men:
		if m.keeper and m.dive > 0.: m.dive -= dt; m.p.x += m.side * 3.2 * dt * float(m.dive > .35); continue
		if state != "play": run(m, home_of(m, true) if state == "goal" or absf(home_of(m, true).y - m.p.y) > 1. else m.p, 4.6, dt); continue
		if owner_ == m:
			if m.keeper: run(m, m.p, 1., dt, Vector2.ZERO)
			else: steer(m, dt)
			m.think -= dt; if m.think < 0.: decide(m)
			continue
		if go[m.team] == m and not (owner_ and owner_.team == m.team) and not (owner_ and owner_.keeper) and not (give >= 0 and give != m.team):
			run(m, p + v * minf(.6, m.p.distance_to(p) * .06) if owner_ == null else owner_.p + owner_.v * .3, 5.4 * lerpf(1., skill, .35) if m.team else 5.2, dt); continue
		if m.keeper: keep_goal(m, dt); continue
		var to := home_of(m); if give >= 0 and give != m.team and to.distance_to(p) < 6.: to = p + (to - p).normalized() * 6.
		run(m, to, 4.8, dt, p if m.p.distance_to(to) < 2. else null)
func keep_goal(m: Man, dt: float):
	var d := -dir(m.team); var coming := v.y * d > 6. and p.y * d > 10. and owner_ == null # the ball comes at the goal
	if coming:
		var T := (m.p.y - p.y) / v.y; var x := p.x + v.x * T
		if T > 0. and T < 1.6 and absf(x) < 4.6:
			run(m, Vector2(clampf(x, -3.4, 3.4), m.p.y), 3.4 * (skill if m.team else 1.), dt, p); if T < .4 and absf(x - m.p.x) > .5: m.dive = .8; m.side = signf(x - m.p.x)
			return
	run(m, home_of(m), 3.6, dt, p)
func saved(m: Man, sure: float) -> bool: # does the keeper stop a ball that passes him?
	if h > 2.5: return false
	var gap := absf(p.x - m.p.x); var ok := (.95 if gap < .7 else lerpf(.8, .1, (gap - .7) / 1.6) if gap < 2.3 else 0.) * clampf(1. - (h - 1.5) * .7, .2, 1.) * clampf(1.2 - v.length() * .016, .5, 1.) * sure; if rng.randf() > ok: return false
	if gap < .8 and v.length() < 21.: owner_ = m; m.press = 0.; m.dive = 0.; v = Vector2.ZERO; vh = 0.
	else: v = Vector2(signf(p.x - m.p.x) * rng.randf_range(3., 7.), -v.y * .3); vh = 2.; m.off = .5; last = m.team; if m.dive <= 0.: m.dive = .7; m.side = signf(p.x - m.p.x)
	sound("kick", 4.); if by_me: say("Saved!", 1.4)
	by_me = false; return true
func catch_():
	for m in men: if m.keeper and v.length() > 7. and not checked and last != m.team and absf(p.y - m.p.y) < .9 and v.y * -dir(m.team) > 0.: checked = true; if saved(m, lerpf(.85, skill, .5) if m.team else .88): return
	var best: Man = null; var bd := 1.05
	for m in every:
		if m.off > 0. or m.dive > 0. or (give >= 0 and give != m.team) or h > (2. if m.keeper else 1.15): continue
		var d: float = m.p.distance_to(p); if d < bd and (v.length() < 15. or rng.randf() < .12): bd = d; best = m
	if best: owner_ = best; best.press = 0.; best.think = .35; last = best.team; if give < 0: by_me = false
func carry(dt: float): # the ball runs just ahead of the feet
	var o := owner_; var sp := o.v.length(); var a := o.v.angle() if sp > .8 else o.a
	if o.keeper: p = o.p + Vector2.from_angle(o.a) * .35; h = 1.05; v = o.v; vh = 0.
	else: var to := o.p + Vector2.from_angle(a) * (.5 + .22 * (.5 + .5 * sin(clock * 9.)) * minf(1., sp / 3.)); p = p.lerp(to, minf(1., dt * 16.)); h = move_toward(h, .125, dt * 3.); v = o.v; vh = 0.
	if state == "play" and not o.keeper and give < 0:
		for m in men: if m.team != o.team and m.off <= 0. and not m.keeper and m.p.distance_to(o.p) < 1.25 and rng.randf() < dt * (.95 * skill if o.me else 1.3 if m.team else 1.1): o.off = .9; owner_ = m; m.press = 0.; m.think = .4; last = m.team; sound("kick", 9.); return
	if give >= 0 and (o.p - p).length() < 2. and give_t < 4.4: give = -1
	if absf(p.x) > W + .4 or absf(p.y) > L + .4: last = o.team; owner_ = null; v = o.v; if o.me: o.off = .5
func pens_step(dt: float):
	t -= dt; var k := men[0]
	if state == "aim":
		aim_x = clampf(aim_x + g.hud.stick.x * dt * 4.5, -3.9, 3.9); run(k, Vector2(sin(g.clock * 2.2) * .5, L - .4), 1.6, dt, p); return
	if k.dive > 0.: k.dive -= dt; k.p.x += k.side * 3.4 * dt * float(k.dive > .25)
	if owner_ == null: fly(dt)
	if state == "fly" and not checked and p.y > L - .7: checked = true; saved(k, .95 * skill)
	if state == "goal" and shots.size() < 5 and not done_: shots.append(true); done_ = true; t = 2.2
	if t < 0.:
		if not done_: shots.append(false)
		done_ = false; if shots.size() < 5: next_shot(); return
		var n: int = shots.count(true); var prize := n * 300 + (700 if n == 5 else 0); g.study.earn(prize); g.study.count("penalties"); stop(""); say("%d of 5 penalties%s" % [n, "\nYou earned " + Study.money(prize) if prize else ""], 5.)
var done_ := false; var tick := 0; var chase := [null, null]

# ---------- showing it
func draw_all(dt: float):
	var B := Vector3(C.x + p.x, ground(p) + h, -C.y - p.y); var r := v * dt / .125; if owner_ == null or not owner_.keeper: if r.length() > .0005: spin = (Basis(Vector3(r.y, 0, r.x).normalized() * -1., minf(r.length(), 1.)) * spin).orthonormalized()
	ball.transform = Transform3D(spin, B); mark.visible = mode == "pens" and state == "aim"
	if mark.visible: var w := clampf(hold / .9, 0., 1.); mark.position = Vector3(C.x + aim_x, ground(Vector2(0, L)) + .3 + 2.45 * w * w, -C.y - L)
	for m in men:
		var s := m.s; var sp := m.v.length(); s.p = C + m.p; s.z = ground(m.p); s.a = m.a; s.v = sp; s.far = s.p.distance_to(g.pos); var c := 9 if state == "goal" and m.press > 0. and m.team == (0 if p.y > 0. else 1) and sp < .6 else 11 if sp > 3.9 else 2 if sp > 2.1 else 1 if sp > .3 else 12 if m.keeper and v.length() > 8. else 0
		g.people.change(s, c); var K: Array = g.people.info[s.who][s.clip]; s.t += dt * (maxf(.4, sp / K[3]) if K[3] > 0. else 1.); if s.mixed < 1.: s.mixed = minf(1., s.mixed + dt * 6.)
		if m.dive > 0.: var k := sin(clampf((.8 - m.dive) / .6, 0., 1.) * PI * .5); s.was = s.a; s.lean = k * 1.35 * m.side * signf(sin(m.a)); s.z += sin(clampf((.8 - m.dive) / .7, 0., 1.) * PI) * .55
		g.people.guests.append(s)
	fan_t -= dt; for i in fans.size():
		var s: Crowd.Someone = fans[i]; if fan_t < 0. and s.clip in [9, 17, 18]: g.people.change(s, [0, 3, 4, 4, 0, 5][i % 6])
		s.t += dt; s.far = s.p.distance_to(g.pos); if s.mixed < 1.: s.mixed = minf(1., s.mixed + dt * 4.)
		g.people.guests.append(s)
	if mode == "match" and g.looked > 1.1 and not g.moves.act: # the camera turns with the game
		var to := p; if holds(0) or state != "play": to = Vector2(me.p.x * .55, L + 6.).lerp(p, .25 if owner_ != me else 0.)
		var e := to - me.p; if e.length() > 3.: g.yaw += clampf(wrapf(e.angle() - g.yaw, -PI, PI), -1., 1.) * minf(1., dt * 1.9); g.pitch = lerpf(g.pitch, .25, minf(1., dt * 2.))
	elif mode == "pens": g.yaw = PI / 2. ; g.pitch = .12
func lines() -> Array: return ["Football", ("%s half" % ["First", "Second"][half - 1]) if mode == "match" else "Penalty %d of 5" % mini(shots.size() + 1, 5)]
func offers() -> Array:
	if on() or not here(): return []
	return ["Play football", func(): g.study.desk.show_football()]
