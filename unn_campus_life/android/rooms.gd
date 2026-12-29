class_name Rooms extends Node3D
# The inside of a building, made when somebody opens its door: the largest straight space behind the door, cut into a corridor, rooms and stairs,
# with real openings in the wall where the outside shows windows. What the rooms are and what stands in them follows the name and kind of the
# building. IT IS A GUESS everywhere: no floor plan or picture of any room was used. Only one building is open at a time.
# Local places: u along the front wall, w into the building, h above the ground floor. In the mesh the colour's alpha is the surface, see shaders/room.gdshader.
static var KIT := {} # furniture shapes, made once
static var shell_mat: ShaderMaterial
var g: Node; var campus: Campus; var b: Dictionary; var at: Vector2; var ux: Vector2; var iw: Vector2; var z0 := 0.; var FH := 3.3; var lv := 1; var kind := ""
var u0 := 0.; var u1 := 0.; var deep := 0.; var out_u0 := false; var stair := [] # [start, first w, last w]
var floors := {} # level -> {rooms, segs, items, shell}
var level := 0; var things: Node3D; var benches := []; var folk: Array = []; var rng := RandomNumberGenerator.new(); var fans: Node3D; var poly: PackedVector2Array
const RUN := 5.6; const LAND := 1.1

# ---------- which door, which kind
static func doors_of(q: Dictionary) -> Array: # places of the doors on the front, as drawn outside
	if q.get("f") == null: return []
	var a := Vector2(q.f[0], q.f[1]); var c := Vector2(q.f[2], q.f[3]); var L := a.distance_to(c); if L < 3.: return []
	var d := (c - a) / L; var l := []
	for s in ([L / 2.] if L < 26. else [L * .2, L / 2., L * .8]): l.append([a + d * s, d])
	return l
static func sort_of(q: Dictionary) -> String:
	var n: String = q.n.to_lower(); var has := func(w: Array) -> bool: return w.any(func(x): return x in n)
	if has.call(["chapel", "church", "chaplaincy"]): return "church"
	if has.call(["library"]) and not has.call(["science"]): return "library"
	if has.call(["ict", "afrihub"]): return "computer"
	if has.call(["bank", "atm"]): return "bank"
	if has.call(["auditorium", "arena", "theatre", "lecture hall", "large hall"]): return "theatre"
	if has.call(["hostel", "nkrumah", "alvan", "njoku", "balewa", "slessor", "eyoita"]): return "hostel"
	if has.call(["restaurant"]): return "food"
	if has.call(["workshop", "laboratory", "works", "carpentry", "electrical unit"]): return "workshop"
	if has.call(["administration", "post office", "doctor", "institute", "press"]): return "office"
	if q.k == "round hall" or q.k == "hall": return "theatre"
	if q.k == "small shop or shed": return "shop" if q.a > 9. else "store"
	if q.k == "bungalow" and q.n == "": return "home"
	return "school"
static func title(k: String) -> String: return {church = "Chapel", library = "Reading hall", computer = "Computer rooms", bank = "Banking hall", theatre = "Hall", hostel = "Hostel rooms", food = "Restaurant", workshop = "Workshop", office = "Offices", shop = "Shop", store = "Store room", home = "House", school = "Lecture rooms"}.get(k, "")

func to(u: float, w: float) -> Vector2: return at + ux * u + iw * w
func back(p: Vector2) -> Vector2: var e := p - at; return Vector2(e.dot(ux), e.dot(iw))
func P(u: float, w: float, h: float) -> Vector3: var q := to(u, w); return Vector3(q.x, z0 + h, -q.y)
func inside(p: Vector2, more := 0.) -> bool: var e := back(p); return e.x > u0 - more and e.x < u1 + more and e.y > .1 - more and e.y < deep + more

func _init(game: Node, q: Dictionary, door: Array):
	g = game; campus = g.campus; b = q; at = door[0]; ux = door[1]; iw = Vector2(-ux.y, ux.x); kind = sort_of(q); rng.seed = hash(q.id); lv = int(q.lv)
	z0 = q.z0 + .47; var tall: float = q.H - .45; if q.k == "small shop or shed": FH = 2.22; lv = 1
	if kind in ["church", "theatre"]: FH = minf(tall - .1, 7.4); lv = 1
	elif lv > 1 and lv * 3.3 > tall + .5: lv = maxi(1, int((tall + .3) / 3.3))
	poly = PackedVector2Array(); for i in range(0, q.r.size(), 2): poly.append(Vector2(q.r[i], q.r[i + 1]))
	# the largest straight space with the door in its front wall
	var most: float = {home = 13., shop = 7., store = 5., church = 34., theatre = 30., library = 34., food = 22.}.get(kind, 19.); var side: float = {home = 8., theatre = 17., church = 11., bank = 9.}.get(kind, 27.)
	var a := -side; var c := side; var best := 0.; var w := .5
	while w <= most:
		if not Geometry2D.is_point_in_polygon(to(0, w), poly): break
		var x := 0.; while x > a and Geometry2D.is_point_in_polygon(to(x - .25, w), poly): x -= .25
		a = maxf(a, x); x = 0.; while x < c and Geometry2D.is_point_in_polygon(to(x + .25, w), poly): x += .25
		c = minf(c, x); if a > -.7 or c < .7: break
		var size := (c - a - .5) * (w - .25); if size > best: best = size; u0 = a + .25; u1 = c - .25; deep = w - .25
		w += .5
	set_meta("fits", best > 5. and deep > 1.7 and u1 - u0 > 1.8 and u0 < -.7 and u1 > .7)
	if lv > 1 and (u1 - u0 < RUN + LAND * 2. + 1. or deep < 4.4 or kind in ["church", "theatre", "shop", "store", "bank", "food", "home"] or (u1 - u0) * deep < 34.): lv = 1

func outside(u: float, w: float) -> bool: var p := to(u, w); return not Geometry2D.is_point_in_polygon(p, poly) and campus.solid_at(p) != 2

# ---------- the plan of one floor: rooms are [u0, w0, u1, w1, what]
func plan(n: int) -> Dictionary:
	var o := {rooms = [], walls = [], segs = PackedFloat32Array(), boxes = [], items = {}, seats = []}; var W := u1 - u0; var R := RandomNumberGenerator.new(); R.seed = hash(b.id) + n * 77
	if kind in ["church", "theatre", "shop", "store", "bank", "food"] or W * deep < 34. or deep < 4.4:
		o.rooms.append([u0, .25, u1, deep, kind]); edge(o, n); fill(o, R, n); return o
	if kind == "home": # sitting room in front, sleeping rooms and kitchen behind
		var m: float = deep * .52; o.rooms.append([u0, .25, u1, m, "living"]); var k := maxi(1, int(W / 3.6)); var step := W / k
		for i in k: o.rooms.append([u0 + step * i, m, u0 + step * (i + 1), deep, "kitchen" if i == k - 1 and k > 1 else "bed"]); wall(o, u0 + step * i, m, u0 + step * (i + 1), m, [[step / 2. - .45, step / 2. + .45, 0., 2.05]])
		for i in range(1, k): wall(o, u0 + step * i, m, u0 + step * i, deep, [])
		edge(o, n); fill(o, R, n); return o
	var thin := deep < 9.6; var c0 := .25 if thin else (deep - 2.3) / 2.; var c1 := c0 + (2. if thin else 2.3); o.corridor = [c0, c1]
	if lv > 1 and stair.is_empty(): var s := clampf(1.6, u0, u1 - RUN - LAND * 2.); if u1 - s < RUN + LAND * 2. + .2: s = u0 + .1
	if lv > 1 and stair.is_empty(): stair = [clampf(1.6, u0 + .1, u1 - RUN - LAND * 2. - .1), c1, minf(c1 + 1.5, deep)]
	var size: float = {hostel = 3.7, office = 4.2, school = 8.4, computer = 9.5, workshop = 13., library = 14.}.get(kind, 7.)
	var what: Array = {hostel = ["hostel"], office = ["office", "office", "class"], school = ["class", "class", "office"], computer = ["computer", "computer", "office"], workshop = ["workshop", "workshop", "office"], library = ["library", "library", "read"]}.get(kind, ["office"])
	# rooms behind the corridor, and in front of it when the building is deep; the hall behind the front door stays open
	for band in ([[c1, deep, true]] if thin else [[.25, c0, false], [c1, deep, true]]):
		var free := [[u0, u1]]
		if band[2] and lv > 1: free = [[u0, stair[0]], [stair[0] + RUN + LAND * 2., u1]]
		elif not band[2] and kind == "library": free = []; o.rooms.append([u0, .25, u1, c0, "library"]) # one large open hall
		elif not band[2] and n == 0: free = [[u0, maxf(u0, -2.3)], [minf(u1, 2.3), u1]]; o.rooms.append([maxf(u0, -2.3), .25, minf(u1, 2.3), c0, "hall"])
		for f in free:
			var L: float = f[1] - f[0]; if L < 2.4:
				if L > .3: wall(o, f[0], c1 if band[2] else c0, f[1], c1 if band[2] else c0, [])
				continue
			var k := maxi(1, roundi(L / size)); var step := L / k
			for i in k:
				var x := f[0] + step * i as float; var door := minf(step / 2., 1.2); var y: float = c1 if band[2] else c0; var kind2: String = what[R.randi() % what.size()]; if step < 5. and kind2 in ["class", "computer", "workshop", "library", "read"]: kind2 = "office"
				o.rooms.append([x, band[0], x + step, band[1], kind2]); wall(o, x, y, x + step, y, [[door - .5, door + .5, 0., 2.1], [door + 1.2, step - .6, 1.5, 2.5]] if step > 4. else [[door - .5, door + .5, 0., 2.1]])
				if x > u0 + .1: wall(o, x, band[0], x, band[1], [])
			if f[1] < u1 - .1: wall(o, f[1], band[0], f[1], band[1], [])
	o.rooms.append([u0, c0, u1, c1, "corridor"])
	if lv > 1: stairs(o, n)
	edge(o, n); fill(o, R, n); return o

func stairs(o: Dictionary, n: int):
	var s: float = stair[0]; var a: float = s + LAND; var e: float = a + RUN; var w: float = stair[1]; var v: float = stair[2]; o.hole = [a, w, e, v] if n > 0 else null
	if v < deep - .3: wall(o, s, v, e + LAND, v, [])
	o.segs.append_array([a + .35, w, e - .35, w]) # the rail
	if n == lv - 1: o.segs.append_array([a, w, a, v])
	if n == 0: o.segs.append_array([e, w, e, v])
	o.stair = true
func wall(o: Dictionary, x0: float, y0: float, x1: float, y1: float, holes: Array, outer := false):
	o.walls.append([Vector2(x0, y0), Vector2(x1, y1), holes, outer]); var a := Vector2(x0, y0); var L := a.distance_to(Vector2(x1, y1)); var d := (Vector2(x1, y1) - a) / maxf(L, .01); var s := 0.; var gaps := holes.filter(func(h): return h[2] <= 0.); gaps.sort_custom(func(p, q): return p[0] < q[0])
	for h in gaps + [[L, L]]:
		var p := a + d * s; var q: Vector2 = a + d * h[0]; if h[0] - s > .02: o.segs.append_array([p.x, p.y, q.x, q.y])
		s = h[1]
func edge(o: Dictionary, n: int): # the outer walls, with windows where there is open air behind
	var H := FH
	for q in [[u0, .25, u1, .25, 0, -1], [u1, .25, u1, deep, 1, 0], [u1, deep, u0, deep, 0, 1], [u0, deep, u0, .25, -1, 0]]:
		var a := Vector2(q[0], q[1]); var c := Vector2(q[2], q[3]); var L := a.distance_to(c); var d := (c - a) / L; var holes := []; var k := int(L / 3.); var step := L / maxi(1, k)
		if kind != "store": for i in k:
			var s := step * (i + .5); var m := a + d * s; if not outside(m.x + q[4] * 1.1, m.y + q[5] * 1.1): continue
			if q[5] == -1 and n == 0 and absf(m.x) < 1.6: continue # the front door is there
			if o.has("stair") and absf(m.y - stair[2]) < .2 and m.x > stair[0] and m.x < stair[0] + RUN + LAND * 2.: continue
			var wide := .55 if step < 2.2 else .85; holes.append([s - wide, s + wide, .95, 2.15] if H < 5. else [s - .7, s + .7, 1.3, H - 1.3])
		wall(o, a.x, a.y, c.x, c.y, holes, true)

# ---------- furniture. Each entry: kind -> [[u, w, turn, colour]]. turn 0 looks along u
func put(o: Dictionary, k: String, u: float, w: float, t := 0., c := Color.WHITE, box := Vector2.ZERO, seat := 0): # box: half size that stops people. seat: 1 = two people can sit here
	if not o.items.has(k): o.items[k] = []
	o.items[k].append([u, w, t, c]); if box != Vector2.ZERO: o.boxes.append([u, w, t, box.x, box.y])
	if seat: o.seats.append([u, w, t, seat])
func fill(o: Dictionary, R: RandomNumberGenerator, n: int):
	var wood := Color(.66, .47, .3)
	for r in o.rooms:
		var a: float = r[0] + .15; var c: float = r[2] - .15; var y0: float = r[1] + .15; var y1: float = r[3] - .15; var W := c - a; var D := y1 - y0; var mu := (a + c) / 2.; var mw := (y0 + y1) / 2.; var far: bool = r[1] > .3 # far: the door is on the low side
		var gate := func(u: float, w: float, m := 1.) -> bool: return n == 0 and absf(u) < 1. + m * .4 and w < 1.9 + m * .5 # keeps the way in free
		var lights := maxi(1, int(W / 3.6)); var rows := maxi(1, int(D / 4.)); for i in lights: for j in rows: put(o, "tube", a + W * (i + .5) / lights, y0 + D * (j + .5) / rows)
		match r[4]:
			"corridor":
				if kind != "library": for i in int(W / 7.): var u := a + 3.5 + i * 7.; if absf(u) > 2.2 and (stair.is_empty() or u < stair[0] - .5 or u > stair[0] + RUN + LAND * 2. + .5): put(o, "notice", u, r[1] + .1 if not far else r[1] + .1, PI / 2., Color.WHITE)
			"hall": if W > 3.: put(o, "plant", a + .35, y0 + .4, 0., Color.WHITE, Vector2(.22, .22)); put(o, "plant", c - .35, y0 + .4, 0., Color.WHITE, Vector2(.22, .22)); put(o, "notice", a + .02, mw, 0.)
			"class", "school": # board at the low end, benches in rows, looking at it
				put(o, "board", a + .06, mw, 0.); put(o, "table", a + 1.2, mw + minf(1., D * .2), PI / 2., wood, Vector2(.65, .35)); var k := maxi(1, int((D - 1.) / 1.75)); var u := a + 2.9
				while u < c - .7:
					for i in k: var w := y0 + .95 + (D - 1.) * (i + .5) / k - .45; if not gate.call(u, w) and not (far and w - y0 < 1.) and not (not far and y1 - w < 1.): put(o, "desk", u, w, PI, wood, Vector2(.42, .62), 1)
					u += 1.15
				for i in maxi(1, int(W / 4.)): put(o, "fan", a + W * (i + .5) / maxi(1, int(W / 4.)), mw)
			"office":
				put(o, "table", mu, mw, 0., wood, Vector2(.7, .38)); put(o, "chair", mu, mw + (.75 if far else -.75), -PI / 2. if far else PI / 2., Color(.2, .22, .28)); put(o, "chair", mu - .4, mw - (.8 if far else -.8), PI / 2. if far else -PI / 2., Color(.5, .2, .16)); put(o, "screen", mu + .3, mw, -PI / 2. if not far else PI / 2.); put(o, "cabinet", c - .3, y1 - .7 if far else y0 + .7, PI, Color(.55, .6, .6), Vector2(.25, .5)); put(o, "fan", mu, mw)
				if D > 3.6: put(o, "shelf", a + .22, y1 - .8 if far else y0 + .8, 0., wood, Vector2(.18, .6))
			"hostel":
				for s in [-1., 1.]: put(o, "bunk", a + .5 if s < 0. else c - .5, y1 - 1.05 if far else y0 + 1.05, PI / 2., [Color(.3, .45, .75), Color(.75, .35, .35), Color(.35, .6, .4)][R.randi() % 3], Vector2(1., .45))
				put(o, "table", mu, y1 - .4 if far else y0 + .4, 0., wood, Vector2(.7, .35)); put(o, "chair", mu, y1 - 1.05 if far else y0 + 1.05, -PI / 2. if not far else PI / 2., Color(.75, .3, .2)); if D > 4.: put(o, "cabinet", a + .3, y0 + 1.6 if far else y1 - 1.6, 0., Color(.6, .45, .3), Vector2(.25, .5))
				put(o, "fan", mu, mw)
			"computer":
				var k := maxi(1, int((D - .8) / 1.9)); put(o, "board", a + .06, mw, 0., Color(1.6, 1.6, 1.6))
				for j in k:
					var u := a + 2.2; var w := y0 + 1. + (D - 1.4) * (j + .5) / k - .2
					while u < c - .8:
						if not gate.call(u, w) and not (far and w - y0 < 1.1): put(o, "table", u, w, 0., Color(.8, .84, .88), Vector2(.7, .36)); put(o, "screen", u, w + .1, -PI / 2.); put(o, "chair", u, w - .62, PI / 2., Color(.16, .2, .3))
						u += 1.55
				put(o, "fan", mu, mw)
			"workshop":
				var u := a + 1.6; var i := 0
				while u < c - 1.:
					for w in (([y0 + .8, y1 - 1.9] if D > 5. else [y0 + .8]) if not far and r[3] < deep - .1 else [y0 + 1.9, y1 - .8] if D > 5. else [y1 - .8]): if not gate.call(u, w): put(o, ["lathe", "bench", "drill"][i % 3], u, w, 0., Color.WHITE, Vector2(.85 if i % 3 < 2 else .35, .4)); i += 1
					u += 2.7
			"library", "read":
				var u := a + 1.; var i := 0
				while u < c - .6:
					if r[4] == "library" and i % 3 < 2 and not (n == 0 and absf(u) < 1.5): var w := y0 + 1.7; while w < y1 - .4: put(o, "shelf", u, w, 0., wood, Vector2(.2, .6)); w += 1.22
					elif u < c - 1.2: var w := y0 + (1.9 if n > 0 or absf(u) > 2.6 or far else 4.); while w < y1 - .6: put(o, "table", u + .3, w, PI / 2., wood, Vector2(.7, .38)); put(o, "chair", u - .4, w, 0., Color(.45, .28, .16)); put(o, "chair", u + 1., w, PI, Color(.45, .28, .16)); w += 1.8
					u += 1.5 if i % 3 != 1 else 1.9; i += 1
				put(o, "fan", mu, mw)
			"church", "theatre":
				var w := y0 + 4.; put(o, "stage", mu, y1 - 1.6, 0., Color.WHITE); o.boxes.append([mu, y1 - 1.5, 0., W / 2., 1.55]); put(o, "table", mu, y1 - 1.5, 0., Color(1, 1, 1)); if r[4] == "church": put(o, "cross", mu, y1 - .1, PI / 2.)
				while w < y1 - 4.5:
					for s in [-1., 1.]: var x := 1.1 + .8; while x < W / 2. - .7: put(o, "pew" if r[4] == "church" else "row", mu + s * x, w, PI / 2., wood if r[4] == "church" else Color(.55, .12, .14), Vector2(.35, .76), 2); x += 1.56
					w += 1.05
				for i in maxi(1, int(D / 6.)): put(o, "fan", mu - W / 4., y0 + 3. + i * 6.); put(o, "fan", mu + W / 4., y0 + 3. + i * 6.)
			"bank":
				var u := a + .8; while u < c - .6: put(o, "counter", u, y0 + D * .62, 0., wood, Vector2(.72, .35)); u += 1.4
				for i in int(W / 1.2): var x := a + .7 + i * 1.2; if not gate.call(x, y0 + .5, 2.): put(o, "chair", x, y0 + .5, PI / 2., Color(.2, .3, .55), Vector2(.25, .25))
			"shop", "store":
				var k := maxi(1, int(W / 1.25)); for i in k: put(o, "goods" if r[4] == "shop" else "shelf", a + W * (i + .5) / k, y1 - .22, PI / 2., Color.WHITE, Vector2(.2, .6))
				if r[4] == "shop" and D > 2.6: put(o, "counter", c - .8, mw, 0., wood, Vector2(.72, .35))
			"food":
				var w := y0 + 2.8; var u := a + 1.4
				while w < y1 - 2.2:
					u = a + 1.4
					while u < c - 1.: put(o, "table", u, w, 0., Color(.78, .6, .42), Vector2(.7, .38)); put(o, "chair", u - .3, w - .7, PI / 2., Color(.95, .95, .9)); put(o, "chair", u + .3, w + .7, -PI / 2., Color(.95, .95, .9)); u += 2.4
					w += 2.6
				u = a + .9; while u < c - .6: put(o, "counter", u, y1 - 1.2, 0., wood, Vector2(.72, .35)); u += 1.4
			"living":
				put(o, "rug", mu, mw, 0., Color(.6, .25, .2)); put(o, "sofa", c - .5, mw, PI, Color(.36, .22, .16), Vector2(.42, .95), 3); put(o, "table", mu + .5, mw, PI / 2., wood * .8, Vector2(.4, .7) * 0.); put(o, "tv", a + .25, mw, 0., Color.WHITE, Vector2(.2, .6)); put(o, "fan", mu, mw); if W > 7.: put(o, "table", a + W * .28, mw, 0., Color(.5, .33, .2), Vector2(.7, .38)); put(o, "chair", a + W * .28 - .3, mw - .7, PI / 2., Color(.5, .33, .2)); put(o, "chair", a + W * .28 + .3, mw + .7, -PI / 2., Color(.5, .33, .2)); put(o, "chair", a + W * .28 + 1., mw, PI, Color(.5, .33, .2))
				if D > 3.4: put(o, "plant", c - .4, y1 - .4, 0., Color.WHITE, Vector2(.2, .2))
			"bed":
				var along := D < 3.4; if D > 2.3: put(o, "bed", c - (1.05 if along else .75), y1 - (.75 if along else 1.05), 0. if along else PI / 2., [Color(.35, .5, .8), Color(.85, .75, .5), Color(.7, .4, .5)][R.randi() % 3], Vector2(1., .72))
				if W > 2.6: put(o, "cabinet", a + .3, y0 + 1., 0., Color(.5, .34, .2), Vector2(.25, .5)); put(o, "fan", mu, mw)
			"kitchen": put(o, "counter", mu, y1 - .4, 0., Color(.85, .85, .82), Vector2(.72, .35)); put(o, "cabinet", c - .35, y0 + 1.3, PI, Color(.92, .93, .95), Vector2(.25, .5) if D > 2.6 else Vector2.ZERO)

# ---------- shapes
class Pen: # collects corners. a: surface number 0 to 9
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var c := PackedColorArray(); var i := PackedInt32Array()
	func quad(p: Array, k: Color, a: int, uv := [Vector2(1, 1), Vector2(1, 1), Vector2(1, 1), Vector2(1, 1)]):
		var m: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized(); var o := v.size(); k.a = (a * 20. + 10.) / 255.; for j in 4: v.append(p[j]); n.append(m); u.append(uv[j]); c.append(k)
		i.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	func box(m: Vector3, s: Vector3, k: Color, a := 0, t := 0.):
		var B := Basis(Vector3.UP, t); var h := s / 2.
		for f in 6:
			var x := Vector3.ZERO; x[f / 2] = 1. if f % 2 else -1.; var y := Vector3(absf(x.y), absf(x.z), absf(x.x)); var z := x.cross(y); var p := []
			for q in [[-1, -1], [-1, 1], [1, 1], [1, -1]]: p.append(m + B * ((x + y * q[0] + z * q[1]) * h))
			quad(p, k, a)
	func mesh() -> ArrayMesh:
		var o := ArrayMesh.new(); if v.is_empty(): return o
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = i; o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return o
static func V(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func legs(p: Pen, x: float, z: float, h: float, c: Color, t := .04):
	for i in [-1, 1]: for j in [-1, 1]: p.box(Vector3(x * i, h / 2., z * j), Vector3(t, h, t), c, 9)
static func thing(k: String) -> ArrayMesh: # looks along x, stands on 0. Surfaces: 0 plain in the instance's colour, 1 floor, 2 wall, 3 wood, 4 lamp, 5 dark plain, 6 ceiling, 7 books, 8 screen, 9 metal
	if KIT.has(k): return KIT[k]
	var p := Pen.new(); var w := Color.WHITE; var d := Color(.12, .12, .13); var s := Color(.62, .64, .67)
	match k:
		"tube": p.box(V(0, -.05, 0), V(1.2, .04, .06), w, 4); p.box(V(0, -.02, 0), V(1.25, .03, .12), w, 5)
		"desk": p.box(V(.32, .74, 0), V(.4, .04, 1.25), w, 3); p.box(V(.32, .55, 0), V(.34, .02, 1.2), w, 3); p.box(V(-.3, .44, 0), V(.3, .04, 1.25), w, 3); p.box(V(-.44, .72, 0), V(.03, .24, 1.25), w, 3); for z in [-.56, .56]: p.box(V(.32, .36, z), V(.05, .72, .05), d, 9); p.box(V(-.3, .21, z), V(.05, .42, .05), d, 9); p.box(V(0, .1, z), V(.68, .04, .04), d, 9); p.box(V(-.42, .55, z), V(.04, .5, .04), d, 9)
		"table": p.box(V(0, .74, 0), V(1.4, .045, .74), w, 3); p.box(V(0, .5, .3), V(1.2, .42, .02), w, 3); legs(p, .63, .31, .72, d, .05)
		"chair": p.box(V(0, .45, 0), V(.44, .05, .44), w, 0); p.box(V(-.2, .74, 0), V(.04, .4, .42), w, 0); legs(p, .18, .18, .43, s, .03)
		"board": p.box(V(0, 1.55, 0), V(.05, 1.25, 3.), Color(.06, .16, .12), 5); p.box(V(.01, .9, 0), V(.1, .04, 3.05), w, 3); for z in [-1.52, 1.52]: p.box(V(.01, 1.55, z), V(.07, 1.32, .05), w, 3)
		"notice": p.box(V(0, 1.5, 0), V(.03, .8, 1.1), Color(.55, .38, .22), 3); for i in 5: p.box(V(.022, 1.38 + .22 * (i % 2), -.4 + i * .2), V(.006, .24, .16), [w, Color(.95, .9, .6), w, Color(.7, .85, .95), w][i], 5)
		"fan": p.box(V(0, -.28, 0), V(.03, .5, .03), w, 5); p.box(V(0, -.55, 0), V(.2, .1, .2), w, 5)
		"blade": for i in 3: p.box(Basis(Vector3.UP, i * TAU / 3.) * V(.42, -.57, 0), V(.62, .012, .13), Color(.82, .82, .8), 5, i * TAU / 3.)
		"cabinet": p.box(V(0, .9, 0), V(.46, 1.8, .95), w, 0); p.box(V(.235, .9, 0), V(.01, 1.7, .012), d, 5); for z in [-.07, .07]: p.box(V(.25, .95, z), V(.02, .14, .02), s, 9)
		"shelf":
			for z in [-.6, .6]: p.box(V(0, 1., z), V(.34, 2., .03), w, 3)
			for i in 5: p.box(V(0, .08 + i * .47, 0), V(.34, .03, 1.2), w, 3); if i < 4: p.box(V(0, .27 + i * .47, 0), V(.26, .31, 1.14), w, 7)
		"goods":
			for z in [-.6, .6]: p.box(V(0, .95, z), V(.36, 1.9, .03), w, 3)
			for i in 5: p.box(V(0, .1 + i * .44, 0), V(.36, .03, 1.2), w, 3); if i < 4: p.box(V(0, .24 + i * .44, 0), V(.26, .24, 1.1), w, 7)
		"screen": p.box(V(0, 1.02, 0), V(.03, .32, .5), d, 5); p.box(V(.018, 1.02, 0), V(.006, .28, .46), w, 8); p.box(V(0, .82, 0), V(.05, .12, .05), d, 5); p.box(V(.05, .772, 0), V(.2, .015, .24), d, 5); p.box(V(.24, .775, 0), V(.15, .02, .4), d, 5)
		"tv": p.box(V(0, .25, 0), V(.4, .5, 1.4), Color(.3, .2, .13), 3); p.box(V(0, .86, 0), V(.05, .62, 1.05), d, 5); p.box(V(.028, .86, 0), V(.006, .56, .98), w, 8)
		"bunk":
			for y in [.42, 1.42]: p.box(V(0, y, 0), V(1.95, .06, .86), s, 9); p.box(V(0, y + .1, 0), V(1.9, .14, .82), w, 0); p.box(V(.78, y + .2, 0), V(.34, .1, .55), Color(.95, .95, .95), 5)
			legs(p, .96, .42, 1.8, s, .05); for i in 4: p.box(V(-.97, .55 + i * .27, .2), V(.03, .03, .4), s, 9)
		"bed": p.box(V(0, .3, 0), V(2., .22, 1.4), Color(.4, .26, .15), 3); p.box(V(0, .5, 0), V(1.95, .2, 1.36), w, 0); p.box(V(1.02, .7, 0), V(.06, .9, 1.42), Color(.4, .26, .15), 3); for z in [-.34, .34]: p.box(V(.74, .64, z), V(.36, .12, .52), Color(.96, .96, .96), 5)
		"sofa": p.box(V(0, .25, 0), V(.8, .34, 1.9), w, 0); p.box(V(-.32, .62, 0), V(.2, .5, 1.9), w, 0); for z in [-.88, .88]: p.box(V(0, .42, z), V(.8, .36, .16), w, 0)
		"rug": p.box(V(0, .008, 0), V(2.6, .012, 1.8), w, 0); p.box(V(0, .012, 0), V(2.3, .012, 1.5), Color(1.3, 1.15, .85), 0)
		"counter": p.box(V(0, .5, 0), V(1.4, 1., .6), w, 3); p.box(V(0, 1.02, 0), V(1.42, .05, .7), s, 9)
		"pew": p.box(V(0, .44, 0), V(.36, .05, 1.52), w, 3); p.box(V(-.2, .7, 0), V(.04, .5, 1.52), w, 3); for z in [-.7, .7]: p.box(V(-.02, .3, z), V(.42, .6, .05), w, 3)
		"row": for z in [-.5, 0., .5]: p.box(V(0, .45, z), V(.42, .1, .44), w, 0); p.box(V(-.2, .78, z), V(.08, .56, .44), w, 0); p.box(V(0, .2, z), V(.1, .4, .06), d, 9)
		"stage": p.box(V(0, .2, 0), V(9., .4, 3.1), Color(.62, .42, .26), 3); p.box(V(0, .1, -1.75), V(2., .2, .4), Color(.62, .42, .26), 3)
		"cross": p.box(V(0, 3.1, 0), V(.08, 1.9, .16), Color(.4, .25, .14), 3); p.box(V(0, 3.4, 0), V(.08, .16, 1.1), Color(.4, .25, .14), 3)
		"plant":
			p.box(V(0, .18, 0), V(.32, .36, .32), Color(.62, .3, .2), 5); p.box(V(0, .37, 0), V(.27, .02, .27), Color(.16, .1, .06), 5)
			for i in 14: # bent leaves
				var t := i * 2.4; var B := Basis(Vector3.UP, t); var h := .75 + .3 * (i % 4) / 3.; var a := .1 + .16 * (i % 3) / 2.
				var q := [[0., .36, .015], [a * .5, .36 + h * .55, .055], [a * 1.3, .36 + h * .9, .05], [a * 2.3, .36 + h * .82, .004]]
				for j in 3: var m: Array = q[j]; var e: Array = q[j + 1]; var L := [B * V(m[0], m[1], -m[2]), B * V(e[0], e[1], -e[2]), B * V(e[0], e[1], e[2]), B * V(m[0], m[1], m[2])]; p.quad(L, Color(.13, .3 + .05 * j, .1), 5); L.reverse(); p.quad(L, Color(.1, .24, .08), 5)
		"lathe": var gr := Color(.24, .42, .36); p.box(V(-.6, .35, 0), V(.4, .7, .5), gr, 5); p.box(V(.6, .35, 0), V(.4, .7, .5), gr, 5); p.box(V(0, .76, 0), V(1.7, .14, .34), s, 9); p.box(V(-.62, 1., 0), V(.44, .4, .42), gr, 5); p.box(V(-.32, 1., 0), V(.14, .24, .24), s, 9); p.box(V(.05, .9, .02), V(.26, .14, .4), gr, 5); p.box(V(.62, .98, 0), V(.3, .24, .2), gr, 5); p.box(V(0, 1., 0), V(.7, .05, .05), s, 9)
		"bench": p.box(V(0, .82, 0), V(1.7, .08, .8), Color(.6, .44, .28), 3); legs(p, .78, .34, .8, Color(.3, .4, .5), .07); p.box(V(-.55, .95, .1), V(.2, .18, .26), Color(.2, .35, .6), 5); p.box(V(.3, .89, 0), V(.3, .05, .12), s, 9)
		"drill": p.box(V(0, .05, 0), V(.6, .1, .5), s, 9); p.box(V(-.12, .9, 0), V(.1, 1.7, .1), s, 9); p.box(V(.05, 1.6, 0), V(.55, .32, .26), Color(.24, .42, .36), 5); p.box(V(.08, .9, 0), V(.36, .05, .34), s, 9); p.box(V(.16, 1.3, 0), V(.05, .36, .05), s, 9)
	KIT[k] = p.mesh(); return KIT[k]

func shell(n: int, o: Dictionary) -> MeshInstance3D: # walls, floor, ceiling and stairs of one floor
	var p := Pen.new(); var h := n * FH; var top := h + FH - .12; var paint: Color = {hostel = Color(.93, .9, .8), office = Color(.9, .91, .88), school = Color(.94, .91, .8), computer = Color(.92, .94, .95), workshop = Color(.85, .87, .84), library = Color(.95, .92, .84), church = Color(.96, .94, .9), home = [Color(.9, .84, .7), Color(.75, .85, .82), Color(.92, .8, .76)][hash(b.id) % 3], theatre = Color(.86, .78, .68)}.get(kind, Color(.92, .9, .84)); var tile: Color = {hostel = Color(.62, .58, .53), workshop = Color(.5, .5, .49), home = Color(.75, .7, .62), church = Color(.72, .66, .58), theatre = Color(.45, .3, .24)}.get(kind, Color(.7, .69, .66))
	var flat := func(a: float, c: float, e: float, f: float, y: float, up: bool, col: Color, s: int):
		if e - a < .02 or f - c < .02: return
		var q := [P(a, c, y), P(a, f, y), P(e, f, y), P(e, c, y)]; if not up: q.reverse()
		p.quad(q, col, s)
	for q in [[h, o.get("hole"), true], [top, [o.hole_up[0], o.hole_up[1], o.hole_up[2], o.hole_up[3]] if o.has("hole_up") else null, false]]:
		var k = q[1]; var col := tile if q[2] else Color(.95, .95, .93); var s := 1 if q[2] else 6
		if k == null: flat.call(u0, .25, u1, deep, q[0], q[2], col, s)
		else: flat.call(u0, .25, u1, k[1], q[0], q[2], col, s); flat.call(u0, k[3], u1, deep, q[0], q[2], col, s); flat.call(u0, k[1], k[0], k[3], q[0], q[2], col, s); flat.call(k[2], k[1], u1, k[3], q[0], q[2], col, s)
	for q in o.walls:
		var a: Vector2 = q[0]; var c: Vector2 = q[1]; var L := a.distance_to(c); if L < .05: continue
		var d := (c - a) / L; var m := Vector2(-d.y, d.x) * .07; var X := [0., L]; for k in q[2]: X.append(k[0]); X.append(k[1])
		X.sort()
		for i in X.size() - 1:
			if X[i + 1] - X[i] < .01: continue
			var mid: float = (X[i] + X[i + 1]) / 2.; var spans := [[0., FH - .1]]; for k in q[2]: if mid > k[0] and mid < k[1]: spans = [[0., k[2]], [k[3], FH - .1]]
			for y in spans:
				if y[1] - y[0] < .01: continue
				for side in ([1.] if q[3] else [1., -1.]):
					var A: Vector2 = a + d * X[i] + m * side * (0. if q[3] else 1.); var C: Vector2 = a + d * X[i + 1] + m * side * (0. if q[3] else 1.); var pts := [P(A.x, A.y, h + y[0]), P(C.x, C.y, h + y[0]), P(C.x, C.y, h + y[1]), P(A.x, A.y, h + y[1])]; var uv := [Vector2(X[i], y[0]), Vector2(X[i + 1], y[0]), Vector2(X[i + 1], y[1]), Vector2(X[i], y[1])]
					if side < 0.: pts.reverse(); uv.reverse()
					p.quad(pts, paint, 2, uv)
		for k in q[2]: # the sides of openings, frames, bars or a door leaf
			var A: Vector2 = a + d * k[0]; var C: Vector2 = a + d * k[1]; var M: Vector2 = (A + C) / 2.; var t := (ux * d.x + iw * d.y).angle(); var white := Color(.93, .93, .9); var dep := .3 if q[3] else .2; var off := m.normalized() * (-.12 if q[3] else 0.)
			var piece := func(e: Vector2, y: float, s: Vector3, col: Color, z: int): var w3 := P(e.x + off.x, e.y + off.y, h + y); p.box(w3, s, col, z, t)
			for e in [A, C]: piece.call(e, (k[2] + k[3]) / 2., Vector3(.07, k[3] - k[2], dep), white if k[2] > 0. else Color(.42, .28, .17), 5 if k[2] > 0. else 3)
			for y in ([k[2], k[3]] if k[2] > 0. else [k[3]]): piece.call(M, y, Vector3(k[1] - k[0] + .07, .07, dep), white if k[2] > 0. else Color(.42, .28, .17), 5 if k[2] > 0. else 3)
			if k[2] > 0.: # burglar bars
				var N := int((k[1] - k[0]) / .28); for i in range(1, N): piece.call(A.lerp(C, float(i) / N), (k[2] + k[3]) / 2., Vector3(.016, k[3] - k[2], .016), Color(.25, .25, .27), 9)
				piece.call(M, (k[2] + k[3]) / 2., Vector3(k[1] - k[0], .03, .03), white, 5)
			else: var leaf: Vector2 = A + m.normalized() * .46 + d * .03; var tt := t + PI / 2.; p.box(P(leaf.x, leaf.y, h + 1.03), Vector3(.92, 2.04, .045), Color(.46, .3, .18), 3, tt) # rooms stand open
	if n == 0: p.box(P(0, .3, 1.05), Vector3(1.05, 2.1, .07), Color(.36, .24, .15), 3, ux.angle()); p.box(P(.38, .36, 1.05), Vector3(.05, .16, .05), Color(.8, .75, .5), 9, ux.angle()); p.box(P(0, .29, 2.3), Vector3(.62, .2, .05), Color(.1, .75, .3), 4, ux.angle())
	if lv > 1 and n < lv - 1: # one flight up
		var s: float = stair[0] + LAND; var N := 18; var mw: float = (stair[1] + stair[2]) / 2.; var wd: float = stair[2] - stair[1] - .1
		for i in N: var x := s + RUN * (i + .5) / N; var y := h + FH * (i + 1) / N; p.box(P(x, mw, y - .11), Vector3(RUN / N + .02, .22, wd), Color(.66, .64, .6), 6, ux.angle())
		for i in 7: var f := i / 6.; p.box(P(s + .35 + (RUN - .7) * f, stair[1] + .03, h + FH * f + .55), Vector3(.03, 1., .03), Color(.2, .3, .5), 9, ux.angle())
		var A := P(s + .35, stair[1] + .03, h + 1.05); var C := P(s + RUN - .35, stair[1] + .03, h + FH + 1.05); var B := (C - A).normalized(); var side := B.cross(Vector3.UP).normalized() * .03; var up := side.cross(B).normalized() * .03
		for q in [[side, up], [up, -side], [-side, -up], [-up, side]]: p.quad([A + q[0] + q[1], C + q[0] + q[1], C + q[0] - q[1], A + q[0] - q[1]], Color(.45, .28, .16), 3)
	if n > 0: # the rail round the opening
		var s: float = stair[0] + LAND; var c := Color(.2, .3, .5); for i in 9: p.box(P(s + .35 + (RUN - .7) * i / 8., stair[1], h + .5), Vector3(.03, 1., .03), c, 9, ux.angle())
		p.box(P(s + RUN / 2., stair[1], h + 1.), Vector3(RUN - .7, .05, .06), Color(.45, .28, .16), 3, ux.angle())
		if n == lv - 1: for y in [.5, 1.]: p.box(P(s, (stair[1] + stair[2]) / 2., h + y), Vector3(.05, .05, stair[2] - stair[1]), c, 9, ux.angle())
	var M := MeshInstance3D.new(); M.mesh = p.mesh(); M.material_override = material(); return M
static func material() -> ShaderMaterial:
	if shell_mat == null: shell_mat = ShaderMaterial.new(); shell_mat.shader = load("res://shaders/room.gdshader"); shell_mat.set_shader_parameter("close", load("res://art/close.png"))
	return shell_mat

# ---------- one floor at a time
func ensure(n: int):
	if n < 0 or n >= lv or floors.has(n): return
	var o := plan(n); if lv > 1 and n < lv - 1 and not stair.is_empty(): o.hole_up = [stair[0] + LAND, stair[1], stair[0] + LAND + RUN, stair[2]]
	o.shell = shell(n, o); add_child(o.shell); floors[n] = o
func show_floor(n: int):
	level = n; ensure(n); for k in floors.keys(): if absi(k - n) > 1: floors[k].shell.queue_free(); floors.erase(k)
	if things: things.queue_free()
	things = Node3D.new(); add_child(things); fans = Node3D.new(); things.add_child(fans); var o: Dictionary = floors[n]; var h := n * FH; var spin: Array = o.items.get("fan", [])
	for k in o.items:
		var l: Array = o.items[k]; var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.mesh = thing(k); m.instance_count = l.size(); var y := h + FH - .12 if k in ["fan", "tube"] else h
		for i in l.size(): var q: Array = l[i]; m.set_instance_transform(i, Transform3D(Basis(Vector3.UP, ux.angle() + q[2]), P(q[0], q[1], y))); m.set_instance_color(i, q[3])
		var M := MultiMeshInstance3D.new(); M.multimesh = m; M.material_override = material(); things.add_child(M); if k in ["tube", "fan", "notice", "rug", "screen"]: M.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in mini(12, spin.size()): var f := MeshInstance3D.new(); f.mesh = thing("blade"); f.material_override = material(); f.position = P(spin[i][0], spin[i][1], h + FH - .12); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; fans.add_child(f)
	benches = []; for q in o.seats: var p := to(q[0], q[1]); var t: float = ux.angle() + q[2]; var d := Vector2.from_angle(t); p -= d * (.3 if q[3] == 1 else 0.); benches.append([p.x, p.y, z0 + h, t + PI / 2.])
	campus.d.benches = benches; g.people.taken.clear(); people(o)
func people(o: Dictionary): # a few people who use the building, more in the daytime
	folk.clear(); var full: float = g.weather.busy(); if kind == "home": full *= .5
	var n := roundi(minf(benches.size() * .3, [3, 5, 8, 11, 14, 16][clampi(g.level, 0, 5)]) * full)
	for i in n:
		var k := rng.randi() % benches.size(); var side := rng.randi() % 2; if g.people.taken.has(k * 2 + side): continue
		var q: Array = benches[k]; var s: Crowd.Someone = g.people.somebody(); s.job = 2; s.clip = 7; s.p = Vector2(q[0], q[1]) + Vector2.from_angle(q[3]) * (.5 if side else -.5) * .62; s.a = q[3] - PI / 2.; s.z = q[2] - .02; g.people.taken[k * 2 + side] = true; folk.append(s)
	for i in roundi((2. if kind in ["shop", "store", "home"] else 4.) * full):
		var r: Array = o.rooms[rng.randi() % o.rooms.size()]; var p := to(rng.randf_range(r[0] + .7, r[2] - .7), rng.randf_range(r[1] + .6, r[3] - .6)); var e := back(p); if level == 0 and absf(e.x) < 1.6 and e.y < 3.: continue
		if hits(e, .45): continue
		var s: Crowd.Someone = g.people.somebody(); s.job = 1; s.clip = [0, 5, 3, 4][rng.randi() % 4]; s.p = p; s.a = rng.randf() * TAU; s.z = z0 + level * FH; folk.append(s)
func hits(e: Vector2, r: float) -> bool: return moved(e, r, level).distance_to(e) > .02

# ---------- walking about. Same questions as in campus.gd, answered for the rooms
func moved(e: Vector2, r: float, n: int) -> Vector2:
	if not floors.has(n): return e
	var o: Dictionary = floors[n]; var S: PackedFloat32Array = o.segs
	for k in 2:
		for q in o.boxes:
			var c := (e - Vector2(q[0], q[1])).rotated(-q[2]); var m := Vector2(clampf(c.x, -q[3], q[3]), clampf(c.y, -q[4], q[4])); var f := c - m; var l := f.length(); if l >= r - .1: continue
			if l > 1e-4: e += (f / l * (r - .1 - l)).rotated(q[2])
			else: var sx: float = q[3] + r - .1 - absf(c.x); var sy: float = q[4] + r - .1 - absf(c.y); e += (Vector2(signf(c.x) * sx, 0) if sx < sy else Vector2(0, (signf(c.y) if c.y else 1.) * sy)).rotated(q[2])
		for i in range(0, S.size(), 4):
			var a := Vector2(S[i], S[i + 1]); var d := Vector2(S[i + 2], S[i + 3]) - a; var t := clampf((e - a).dot(d) / maxf(d.length_squared(), 1e-6), 0., 1.); var f := e - a - d * t; var l := f.length(); if l < r and l > 1e-5: e += f / l * (r - l)
	return Vector2(clampf(e.x, u0 + r, u1 - r), clampf(e.y, .25 + r, deep - r))
func push(p: Vector2, r: float) -> Vector2: var e := moved(back(p), minf(r, .3), on_floor(g.z)); return to(e.x, e.y)
func on_floor(z: float) -> int: return clampi(int(floorf((z - z0 + .7) / FH)), 0, lv - 1)
func floor_at(p: Vector2, z: float) -> float: # the stairs are a slope; of two that lie over each other the nearer one counts
	var e := back(p); var h := z - z0
	if lv > 1 and e.x > stair[0] + LAND and e.x < stair[0] + LAND + RUN and e.y > stair[1] and e.y < stair[2]:
		var t: float = (e.x - stair[0] - LAND) / RUN; return z0 + (t + clampf(roundf(h / FH - t), 0., lv - 2.)) * FH
	return z0 + clampf(roundf(h / FH), 0., lv - 1.) * FH
func solid(p: Vector2, h: float) -> bool: # for the camera
	var e := back(p); var n := on_floor(g.z); if e.x < u0 + .15 or e.x > u1 - .15 or e.y < .4 or e.y > deep - .15: return true
	if h > z0 + (n + 1) * FH - .3 and not (lv > 1 and e.y > stair[1] - .1 and e.y < stair[2]): return true
	if not floors.has(n): return false
	var S: PackedFloat32Array = floors[n].segs
	for i in range(0, S.size(), 4):
		if lv > 1 and absf(S[i + 1] - stair[1]) < .01 and absf(S[i] - stair[0] - LAND - .35) < .01: continue # one sees through the rail
		if Geometry2D.get_closest_point_to_segment(e, Vector2(S[i], S[i + 1]), Vector2(S[i + 2], S[i + 3])).distance_squared_to(e) < .04: return true
	return false
func at_door() -> bool: var e := back(g.pos); return level == 0 and absf(e.x) < 1.1 and e.y < 1.7
func note() -> String:
	var e := back(g.pos); var s := ""; if floors.has(level): for r in floors[level].rooms: if e.x > r[0] and e.x < r[2] and e.y > r[1] and e.y < r[3]: s = {"class": "Lecture room", "school": "Lecture room", "office": "Office", "hostel": "Hostel room", "computer": "Computer room", "workshop": "Workshop", "library": "Book shelves", "read": "Reading room", "hall": "Entrance hall", "corridor": "Corridor", "living": "Sitting room", "bed": "Bedroom", "kitchen": "Kitchen"}.get(r[4], title(r[4])); break
	return s + ("" if lv < 2 else ", ground floor" if level == 0 else ", floor %d" % level) + " (inside is a guess)"
func step(dt: float):
	var n := on_floor(g.z); if n != level: show_floor(n)
	for k in [n + 1, n - 1]: if k >= 0 and k < lv and not floors.has(k) and lv > 1 and back(g.pos).distance_to(Vector2(stair[0] + RUN / 2., stair[1])) < 9.: ensure(k); break
	for s in folk: s.t += dt; s.far = s.p.distance_to(g.pos)
	if fans: for f in fans.get_children(): f.rotation.y = g.clock * 9.
