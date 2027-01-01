class_name Study extends Node3D
# Student life: tasks and levels, naira, energy, work, races, and the way to a place. What there is to do is written in tasks.gd, the pages are in desk.gd.
var g: Node; var desk: Desk
var level := 0; var naira := 2000; var energy := 1.; var done := {}; var counts := {}; var best := {}; var marks := {} # what is kept between games
var now := {} # what one is doing: {kind, name, steps, i, left, ...}
var goal := {} # a place chosen on the map: {p, name}
var way := PackedVector2Array(); var far := 0.; var aim_at = null; var aim_h := 0.; var hint := ""; var asked := 0.; var way_from := Vector2(1e9, 0); var way_to := Vector2(1e9, 0)
var walk := AStar2D.new(); var road := AStar2D.new(); var arrows: MultiMeshInstance3D; var pillar: MeshInstance3D; var chime: AudioStreamPlayer
var guest = null; var was_v := 0.; var fed := 0.; var warned := 0.; var rng := RandomNumberGenerator.new(); var stall_by = null

func _init(game: Node):
	g = game; rng.randomize(); var net: Crowd = g.people; for i in net.P.size(): walk.add_point(i, net.P[i]); road.add_point(i, net.P[i])
	for k in net.E.size() / 6:
		var a := int(net.E[k * 6]); var b := int(net.E[k * 6 + 1]); if a == b: continue
		walk.connect_points(a, b)
		if g.traffic.ok[k] == 1: road.connect_points(a, b, net.E[k * 6 + 4] == 0.)
	for i in net.P.size(): if road.get_point_connections(i).is_empty(): road.set_point_disabled(i)
	var q := PlaneMesh.new(); q.size = Vector2(1.1, 1.1); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.mesh = q; m.instance_count = 16; m.visible_instance_count = 0
	arrows = MultiMeshInstance3D.new(); arrows.multimesh = m; arrows.material_override = look(0.); arrows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; arrows.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 1500, 8000)); add_child(arrows)
	var c := CylinderMesh.new(); c.top_radius = 1.; c.bottom_radius = 1.; c.height = 1.; c.radial_segments = 20; c.rings = 0; c.cap_top = false; c.cap_bottom = false
	pillar = MeshInstance3D.new(); pillar.mesh = c; pillar.material_override = look(1.); pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; pillar.visible = false; add_child(pillar)
	chime = AudioStreamPlayer.new(); chime.stream = load("res://sound/good.wav"); chime.volume_db = -9.; add_child(chime)
	var s = g.cfg.get_value("study", "all", {})
	if s is Dictionary: # an odd or old file must never stop the game
		level = clampi(int(s.get("level", 0)), 0, Tasks.LEVELS.size()); naira = maxi(0, int(s.get("naira", 2000))); energy = clampf(float(s.get("energy", 1.)), 0., 1.)
		for k in ["done", "counts", "best", "marks"]: if s.get(k) is Dictionary: set(k, s[k])
func look(k: float) -> ShaderMaterial: var s := ShaderMaterial.new(); s.shader = load("res://shaders/guide.gdshader"); s.set_shader_parameter("kind", k); return s
func keep(): g.cfg.set_value("study", "all", {level = level, naira = naira, energy = energy, done = done, counts = counts, best = best, marks = marks}); g.save()
func restart(): stop(); level = 0; naira = 2000; energy = 1.; done = {}; counts = {}; best = {}; marks = {}; keep()

# ---------- money, marks, levels
static func money(n: int) -> String:
	var s := str(absi(n)); var o := ""; while s.length() > 3: o = "," + s.right(3) + o; s = s.left(-3)
	return ("-" if n < 0 else "") + "₦" + s + o
func title() -> String: return Tasks.LEVELS[level].name if level < Tasks.LEVELS.size() else "Graduate"
func gpa() -> float: # out of 5, from the best result of every test
	if marks.is_empty(): return -1.
	var s := 0.; for k in marks: s += float(marks[k])
	return s / marks.size() * 5.
func tell(s: String, long := 4.): g.hud.say_now(s); g.hud.said_t = long
func earn(n: int, job := false):
	naira += n; if job: counts.earned = int(counts.get("earned", 0)) + n
func pay(n: int) -> bool:
	if naira < n: return false
	naira -= n; return true
func open_tasks() -> Array: return Tasks.LEVELS[level].tasks if level < Tasks.LEVELS.size() else []
func locked(t: Dictionary) -> bool: # some tasks come last
	if not t.has("after"): return false
	var n := 0; for q in open_tasks(): n += int(done.has(q.id))
	return n < t.after
func finish(t: Dictionary):
	done[t.id] = 1; earn(t.pay); chime.play(); var all := open_tasks().all(func(q): return done.has(q.id))
	if all: level += 1; earn(10000); tell("%s  +%s\nYou are now: %s!" % [t.name + " done", money(t.pay + 10000), title()], 7.)
	else: tell("%s done!  +%s" % [t.name, money(t.pay)])
	keep(); if not all: check_counts()
func check_counts(): # tasks that only count what one has done
	for t in open_tasks(): if t.has("count") and not done.has(t.id) and int(counts.get(t.count, 0)) >= t.n: finish(t); return
func count(k: String): counts[k] = int(counts.get(k, 0)) + 1

# ---------- beginning and ending things
func stop(why := ""):
	now = {}; guest = null; aim_at = null; way.clear(); asked = 0.; hint = ""; if why != "": tell(why)
func start(d: Dictionary): stop(); now = d; now.i = 0; now.left = -1.; goal = {}; step_on(0)
func begin_task(t: Dictionary):
	if locked(t): tell("Finish the other tasks first"); return
	if t.has("count"): tell(t.say); return
	start({kind = "task", name = t.name, task = t, steps = t.steps})
func step_on(i: int):
	now.i = i; now.left = -1.; aim_at = null; asked = 0.
	if i >= now.steps.size():
		var d := now; stop()
		if d.kind == "task": finish(d.task)
		elif d.kind == "keke": earn(d.pay, true); count("keke"); chime.play(); tell("Your passenger pays %s" % money(d.pay)); keep(); check_counts()
		elif d.kind == "parcel": earn(d.pay, true); count("parcel"); chime.play(); tell("Parcel delivered  +%s" % money(d.pay)); keep(); check_counts()
		return
	var s: Dictionary = now.steps[i]; find_aim()
	if s.has("limit") and aim_at != null: now.left = roundf(length(path(g.pos, aim_at, false)) / 3.2 * s.limit + 45.)
func building(id: String): for b in g.campus.d.buildings: if b.id == id: return b
static func out_of(e: Array, d := 1.) -> Vector2: return e[0] + Vector2(e[1].y, -e[1].x) * d # a spot before a door
func door_at(id: String, k := 1) -> Vector2: var l := Rooms.doors_of(building(id)); return out_of(l[mini(k, l.size() - 1)])
func nearest(l: Array, f: Callable):
	var b = null; var bd := 1e9; for q in l: var d: float = g.pos.distance_to(f.call(q)); if d < bd: bd = d; b = q
	return b
func find_aim(): # where the present step is
	var s: Dictionary = now.steps[now.i]; aim_h = 0.
	match s.t:
		"ride":
			var o = nearest(g.parked.filter(func(q): return not q.gone and (s.type == "" or q.type == s.type)), func(q): return q.p); if o: aim_at = o.p; hint = "Get into a %s" % ("vehicle" if s.type == "" else Hud.NAMES[s.type])
		"at": aim_at = s.p; hint = s.say
		"room": aim_at = door_at(s.b, s.get("door", 1)); var n: String = building(s.b).n.get_slice(" (", 0).get_slice(",", 0); hint = "Go to " + n
		"eat":
			var l := [door_at("B0623")]; for q in g.campus.d.stalls: l.append(Vector2(q[0], q[1])); aim_at = nearest(l, func(q): return q); hint = "Buy food"

# ---------- work
func spot(from: Vector2, near: float, most: float): # a place at the side of a road where a keke can stop
	var net: Crowd = g.people
	for tries in 400:
		var k: int = rng.randi() % g.traffic.ok.size(); if g.traffic.ok[k] != 1: continue
		var a: Vector2 = net.P[int(net.E[k * 6])]; var b: Vector2 = net.P[int(net.E[k * 6 + 1])]; var l := a.distance_to(b); if l < 14.: continue
		var m := a.lerp(b, rng.randf_range(.3, .7)); var d := m.distance_to(from); if d < near or d > most: continue
		var side := (b - a).normalized().orthogonal() * (1. if rng.randf() < .5 or net.E[k * 6 + 4] == 1. else -1.); var p: Vector2 = m + side * (net.E[k * 6 + 2] / 2. + 1.1)
		if g.campus.inside(p.x, p.y) or g.campus.push(p, .5, []).distance_to(p) > .05: continue
		var r := path(from, m, true); var on := road.get_id_path(road.get_closest_point(from), road.get_closest_point(m)); if on.is_empty(): continue
		return {p = p, m = m, a = (m - p).angle(), name = near_name(p), far = length(r)}
	return null
func near_name(p: Vector2) -> String:
	var n := "campus"; var d := 1e9
	for q in g.campus.d.places: var e := p.distance_to(Vector2(q[1], q[2])); if e < d: d = e; n = q[0]
	for q in g.campus.d.buildings: if q.n != "": var e := p.distance_to(Vector2(q.x, q.y)); if e < d and not "tell us" in q.n: d = e; n = q.n.get_slice(" (", 0).get_slice(",", 0)
	return n
func bring_keke(): # one waits at the road near by, so that the work can begin
	if g.drive and g.drive.o.type == "keke": return
	var l: Array = g.parked.filter(func(q): return q.type == "keke" and not q.gone and float(q.get("hurt", 0.)) < .5); if l.is_empty() or l.any(func(q): return q.p.distance_to(g.pos) < 130.): return
	l.sort_custom(func(x, y): return x.p.distance_to(g.pos) > y.p.distance_to(g.pos)); var o: Dictionary = l[0]
	for tries in 40:
		var q = spot(g.pos, 10., 30. + tries * 4.); if q == null: continue
		if g.parked.any(func(e): return e.p.distance_to(q.p) < 5.) or g.campus.push(q.p, 1.6, []).distance_to(q.p) > .1: continue
		o.p = q.p; o.a = q.a + PI / 2.; o.z = g.campus.floor_at(o.p.x, o.p.y); o.pitch = 0.; g.settle(o); g.around_at = Vector2(1e9, 0); return
func work_keke():
	var a = spot(g.pos, 90., 420.); var b = spot(a.p, 260., 900.) if a else null; if b == null: tell("Nobody needs a ride here. Try another place."); return
	bring_keke()
	var fare := 200 + int(b.far * .7 / 50.) * 50; start({kind = "keke", name = "Keke ride", pay = fare, a = a, b = b, steps = [{t = "ride", type = "keke"}, {t = "at", p = a.p, stop = true, say = "Pick up your passenger"}, {t = "at", p = b.p, stop = true, say = "Drive to " + b.name}]})
	guest = {who = rng.randi() % 5, tint = Color.hex((Crowd.SHIRTS[rng.randi() % Crowd.SHIRTS.size()] << 8) | 255), p = a.p, a = a.a, h = g.campus.floor_at(a.p.x, a.p.y)}; tell("A passenger is waiting near " + a.name)
func work_parcel():
	var l: Array = g.campus.d.buildings.filter(func(q): return q.n != "" and not "guess" in q.n and not "tell us" in q.n and not Rooms.doors_of(q).is_empty())
	var a = pick(l, g.pos, 30., 350.); if a == null: a = pick(l, g.pos, 30., 1100.)
	var b = pick(l, Vector2(a.x, a.y), 180., 700.) if a else null; if b == null: tell("No parcels here. Try another place."); return
	var pa := door_at(a.id); var pb := door_at(b.id); var fee := 400 + int(length(path(pa, pb, false)) * 1.1 / 50.) * 50; var na: String = a.n.get_slice(" (", 0).get_slice(",", 0); var nb: String = b.n.get_slice(" (", 0).get_slice(",", 0)
	start({kind = "parcel", name = "Delivery", pay = fee, steps = [{t = "at", p = pa, r = 3.6, do = "Take parcel", say = "Fetch the parcel at " + na}, {t = "at", p = pb, r = 3.6, do = "Hand over", say = "Bring it to " + nb, limit = 1.15}]})
func pick(l: Array, p: Vector2, near: float, most: float):
	var q := l.filter(func(b): var d := p.distance_to(Vector2(b.x, b.y)); return d > near and d < most); return q[rng.randi() % q.size()] if q else null

# ---------- races
func race_way(r: Array) -> PackedVector2Array:
	var o := PackedVector2Array(); var car: bool = r[2] == "sedan"; var A := road if car else walk; var ids := []
	for n in r[3]: for q in g.campus.d.places: if q[0] == n: ids.append(A.get_closest_point(Vector2(q[1], q[2])))
	for i in ids.size() - 1:
		var l := A.get_point_path(ids[i], ids[i + 1])
		if not o.is_empty() and l.size() > 0: l.remove_at(0)
		o.append_array(l)
	return o
func medal(r: Array, long: float, t: float) -> String:
	for i in 3: if t <= r[4][i] * long / 100.: return ["Gold", "Silver", "Bronze"][i]
	return ""
func begin_race(r: Array):
	var w := race_way(r); var long := length(w); var gates := []; var run := 0.; var next := 90.
	for i in range(1, w.size()):
		var l := w[i - 1].distance_to(w[i]); while run + l > next and long - next > 45.: gates.append([w[i - 1].lerp(w[i], (next - run) / l), i]); next += 90.
		run += l
	gates.append([w[w.size() - 1], w.size() - 1]); var a := (w[1] - w[0]).angle(); g.go(w[0].x, w[0].y, a)
	if r[2] != "":
		var l: Array = g.parked.filter(func(q): return q.type == r[2] and not q.gone and float(q.get("hurt", 0.)) < .2); if l.is_empty(): tell("No vehicle is free now"); return
		var o: Dictionary = l[rng.randi() % l.size()]; o.p = w[0]; o.a = a; o.z = g.campus.floor_at(o.p.x, o.p.y); o.pitch = 0.; g.settle(o); g.around_at = Vector2(1e9, 0); g.board(o, true)
	start({kind = "race", name = r[1], race = r, way = w, gates = gates, long = long, t = 0., going = false, steps = [{t = "gate"}]}); now.i = 0; aim_at = gates[0][0]; now.gate = 0; tell("%s: %d metres. The clock starts when you move." % [r[1], roundi(long)])
func race(dt: float):
	var r: Array = now.race; var riding: bool = (g.drive != null and g.drive.o.type == r[2]) if r[2] != "" else g.drive == null; if not now.going and (g.vel.length() > .5 or (g.drive and absf(g.drive.v) > .5)): now.going = true
	if now.going: now.t += dt
	hint = "Gate %d of %d   %s" % [now.gate + 1, now.gates.size(), clock(now.t)]
	if now.t > now.long / 100. * 90. + 60.: stop("The race is over. Try again from Tasks."); return
	if not riding: hint = "This race is %s" % ("on foot" if r[2] == "" else "with a " + Hud.NAMES[r[2]]); return
	if g.pos.distance_to(now.gates[now.gate][0]) > (13. if r[2] == "sedan" else 9.): return
	now.gate += 1
	if now.gate < now.gates.size(): aim_at = now.gates[now.gate][0]; asked = 0.; chime.pitch_scale = 1.3; chime.play(); chime.pitch_scale = 1.; return
	var t: float = now.t; var m := medal(r, now.long, t); var old: float = float(best.get(r[0], 1e9)); var prize: int = {Gold = 3000, Silver = 1500, Bronze = 700}.get(m, 200); if t < old: best[r[0]] = t
	stop(); earn(prize); count(r[0]); chime.play(); tell("Finished in %s%s\n%s  +%s" % [clock(t), "  New best!" if t < old and old < 1e8 else "", m + " medal" if m != "" else "No medal this time", money(prize)], 7.); keep(); check_counts()
static func clock(t: float) -> String: return "%d:%04.1f" % [int(t) / 60, fmod(t, 60.)]

# ---------- the way
static func length(l: PackedVector2Array) -> float:
	var s := 0.; for i in range(1, l.size()): s += l[i - 1].distance_to(l[i])
	return s
func path(a: Vector2, b: Vector2, car: bool) -> PackedVector2Array:
	var A := road if car else walk; var l := A.get_point_path(A.get_closest_point(a), A.get_closest_point(b), true); var o := PackedVector2Array([a])
	if a.distance_to(b) < 25. or l.size() < 2: o.append(b); return o
	# start and end at the nearest spot of the road, not at its corner
	var q := Geometry2D.get_closest_point_to_segment(a, l[0], l[1]); var e := Geometry2D.get_closest_point_to_segment(b, l[l.size() - 2], l[l.size() - 1]); l[0] = q; l[l.size() - 1] = e; o.append_array(l); o.append(b); return o
func target(): return goal.p if goal.has("p") else aim_at
func find_way():
	var to = target(); if to == null: way.clear(); far = 0.; way_to = Vector2(1e9, 0); return
	if g.indoors: way.clear(); far = g.pos.distance_to(to); return
	if way_to == to and way_from.distance_to(g.pos) < 6. and not way.is_empty(): return
	way_from = g.pos; way_to = to
	if now.get("kind", "") == "race" and goal.is_empty(): # the race goes along its own road
		way = PackedVector2Array([g.pos]); var from: int = now.gates[now.gate - 1][1] if now.gate > 0 else 1; var till: int = now.gates[now.gate][1]; var d := 1e9; var at := from
		for i in range(from, till + 1): var e: float = g.pos.distance_to(Geometry2D.get_closest_point_to_segment(g.pos, now.way[i - 1], now.way[i])); if e < d: d = e; at = i
		for i in range(at, till): way.append(now.way[i])
		way.append(to)
	else: way = path(g.pos, to, g.drive != null and g.drive.o.type != "bike")
	far = length(way)
func show_way():
	var m := arrows.multimesh; var n := 0
	if way.size() > 1 and not g.indoors and g.mode != 2:
		var next := 5. if not g.drive else 9.; var step := 5. if not g.drive else 9.; var run := 0.
		for i in range(1, way.size()):
			var l := way[i - 1].distance_to(way[i]); if l < .01: continue
			var d := (way[i] - way[i - 1]) / l
			while next < run + l and n < m.instance_count and next < far - 1.5:
				var p := way[i - 1] + d * (next - run); var h: float = g.campus.floor_at(p.x, p.y); var up := Vector3(-(g.campus.floor_at(p.x + .5, p.y) - h) * 2., 1., (g.campus.floor_at(p.x, p.y + .5) - h) * 2.); if up.length() > 1.5: up = Vector3.UP
				var f := Vector3(d.x, 0, -d.y); up = up.normalized(); f = (f - up * f.dot(up)).normalized(); m.set_instance_transform(n, Transform3D(Basis(up.cross(-f), up, -f).scaled_local(Vector3(1.1, 1., 1.5) if not g.drive else Vector3(1.9, 1., 3.8)), Vector3(p.x, h + .09, -p.y))); m.set_instance_color(n, Color(fmod(next * .021, 1.), 0, 0, .85 * (1. - float(n) / 17.))); n += 1; next += step
			run += l; if n >= m.instance_count: break
	m.visible_instance_count = n; var to = target(); pillar.visible = to != null and g.mode != 2
	if to != null:
		var inn: bool = g.indoors != null; var h: float = g.z if inn else g.campus.height(to.x, to.y); var tall := 2.2 if inn else 26.; var wide := .35 if inn else 1.1 if now.get("kind", "") != "race" else 4.; pillar.transform = Transform3D(Basis.from_scale(Vector3(wide, tall, wide)), Vector3(to.x, h + tall / 2., -to.y)); if inn and not goal.is_empty(): pillar.visible = false

# ---------- in a building
func room_now() -> Array: # [kind, name] of the room one stands in
	var r = g.indoors; if r == null or not r.floors.has(r.level): return ["", ""]
	var e: Vector2 = r.back(g.pos); for q in r.floors[r.level].rooms: if e.x > q[0] and e.x < q[2] and e.y > q[1] and e.y < q[3]: return [q[4], q[5] if q.size() > 5 else ""]
	return ["", ""]
func seek(s: Dictionary): # show the room one looks for
	var r = g.indoors; if r.b.id != s.b: aim_at = null; hint = "Go out, then to " + building(s.b).n.get_slice(" (", 0).get_slice(",", 0); return
	var on := -1; var best_d := 1e9; var name := ""
	for n in r.floors: for q in r.floors[n].rooms: if q[4] == s.kind: var p: Vector2 = r.to((q[0] + q[2]) / 2., (q[1] + q[3]) / 2.); var d: float = g.pos.distance_to(p) + absi(n - r.level) * 1000.; if d < best_d: best_d = d; on = n; name = q[5] if q.size() > 5 else "the room"; aim_at = p
	if on < 0: aim_at = null; hint = "Look on the other floors" if r.lv > 1 else "Not in this part. Try another door."
	elif on != r.level: aim_at = r.to(r.stair[0] + (.4 if on > r.level else 1.) , r.stair[1] + .3) if not r.stair.is_empty() else null; hint = "%s is on %s" % [name, "the ground floor" if on == 0 else "floor %d" % on]
	else: hint = "Find " + name

# ---------- what one can do here: [words on the button, what happens]
func offer() -> Array:
	if g.passing or g.mode == 2 or not g.doors.on.is_empty() or g.ballgame.on(): return []
	if not now.is_empty() and now.i < now.steps.size():
		var s: Dictionary = now.steps[now.i]
		if s.t == "room" and g.indoors and g.indoors.b.id == s.b and room_now()[0] == s.kind: return [s.do, perform.bind(s)]
		if s.t == "at" and s.has("do") and not g.indoors and not g.drive and g.pos.distance_to(s.p) < s.r: return [s.do, func(): step_on(now.i + 1)]
	if g.drive: return []
	if g.indoors:
		var k: String = room_now()[0]
		if k == "food": return ["Buy food", func(): desk.food("Restaurant", Tasks.FOOD)]
		if k == "shop": return ["Buy", func(): desk.food("Shop", Tasks.SNACKS)]
		if k == "hostel" and energy < .95: return ["Sleep", sleep]
	elif stall_by != null: return ["Buy food", func(): desk.food("Food stall", Tasks.STALL)]
	return g.ballgame.offers()
func act(): var o := offer(); if not o.is_empty() and g.moves.act.is_empty(): g.hud.let_go(); o[1].call()
func perform(s: Dictionary):
	now.left = -1.
	if s.has("quiz"): desk.quiz(s.quiz, tested.bind(s.quiz))
	elif s.has("work"): desk.work(s.work, worked)
	else:
		step_on(now.i + 1); tell(s.say, 5.)
func tested(part: float, what: String):
	marks[what] = maxf(part, float(marks.get(what, 0.)))
	if part >= .59: step_on(now.i + 1)
	else: tell("%d percent. You need 60. Try again." % roundi(part * 100.))
func worked(ok: bool):
	if ok: step_on(now.i + 1)
	else: tell("Not good enough yet. Try again.")
func eat(f: Array) -> bool:
	if not pay(f[1]): return false
	energy = minf(1., energy + f[2]); count("meals"); chime.play(); if not now.is_empty() and now.steps[now.i].t == "eat" and f[2] > .2: step_on(now.i + 1)
	keep(); return true
func sleep(): energy = 1.; g.hud.dark = 1.; tell("You slept well"); keep()

# ---------- every moment
func step(dt: float):
	asked -= dt; fed -= dt; warned -= dt; var fast: float = g.vel.length() if not g.drive else 0.
	energy = maxf(0., energy - dt * (.0016 if fast > 4. else .0008 if fast > .5 else .0001 if g.moves.rest != "" else .0004)); if g.moves.rest in ["bench", "ground"]: energy = minf(maxf(energy, .5), energy + dt * .006) # sitting helps a little
	if energy < .1:
		g.moves.wind = minf(g.moves.wind, .3); g.moves.tired = true
		if warned < 0.: warned = 60.; tell("You are hungry and tired. Eat something, sit down or sleep.")
	if fed < 0.:
		fed = .5; stall_by = null; if not g.indoors and not g.drive: for q in g.campus.d.stalls: if g.pos.distance_to(Vector2(q[0], q[1])) < 3.2: stall_by = q
	if goal.has("p") and g.pos.distance_to(goal.p) < (14. if g.drive else 7.): tell("You have arrived: " + goal.name); goal = {}; chime.play(); asked = 0.
	if not now.is_empty(): going(dt)
	if asked < 0.: asked = .25; find_way(); show_way()
	if guest != null: # the passenger waves, then rides behind
		if guest.has("p"):
			if g.pos.distance_to(guest.p) < 90.: g.people.riders.append([guest.who, Transform3D(Basis(Vector3.UP, guest.a + PI / 2.), Vector3(guest.p.x, guest.h, -guest.p.y)), 9, g.clock, guest.tint])
		elif g.drive and g.drive.o.type == "keke": g.people.riders.append([guest.who, g.drive.car.g.transform * Transform3D(Basis(Vector3.UP, PI / 2.), Vector3(-.62, .72 - g.people.info[guest.who][7][4] + .07, -.2)), 7, g.clock, guest.tint])
func going(dt: float):
	if now.kind == "race": race(dt); return
	if now.left >= 0.: now.left -= dt; if now.left < 0.: stop("You are too late. Start again from Tasks." if now.kind == "task" else "Too late, the parcel went back."); return
	var s: Dictionary = now.steps[now.i]
	if now.kind == "keke":
		now.away = now.get("away", 0.) + dt if g.drive == null and now.i > 0 else 0.
		if now.away > 40.: stop("Your passenger found another keke."); return
	match s.t:
		"ride":
			if g.drive and (s.type == "" or g.drive.o.type == s.type): step_on(now.i + 1)
			elif asked < 0.: find_aim()
		"at":
			if s.has("stop") and g.drive and g.pos.distance_to(s.p) < 8.:
				hint = "Stop here"
				if absf(g.drive.v) < .6:
					if now.i == 1: guest.erase("p"); was_v = 0.; tell("Passenger: Take me to %s, please." % now.b.name)
					step_on(now.i + 1); return
			elif s.has("stop"): hint = s.say if g.drive else "Get back into the keke"
			if now.kind == "keke" and now.i == 2 and g.drive: # hard knocks cost part of the fare
				var v := absf(g.drive.v); if was_v - v > 3.5 and now.pay > 200: now.pay = maxi(200, now.pay - 100); tell("Passenger: Easy, driver!")
				was_v = v
		"room":
			if asked < 0.:
				if g.indoors: seek(s)
				else: find_aim()
		"eat": if asked < 0.: find_aim()

# ---------- one or two lines for the picture
func lines() -> Array:
	if g.ballgame.on(): return g.ballgame.lines()
	var a := ""; var b := ""
	if not goal.is_empty(): a = "To " + goal.name
	elif not now.is_empty(): a = now.name; b = hint
	elif level < Tasks.LEVELS.size(): a = "Tap Tasks to begin" if done.is_empty() else "Tap Tasks to go on"
	if target() != null and way.size() > 1: b += ("" if b == "" else "   ") + ("%d m" % (int(far / 10.) * 10) if far > 30. else "here")
	if not now.is_empty() and now.left >= 0.: b += "   %d:%02d left" % [int(now.left) / 60, int(now.left) % 60]
	return [a, b]
