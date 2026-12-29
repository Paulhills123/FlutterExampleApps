class_name Doors extends RefCounted
# Getting in and out of a vehicle like a person: walk round to the driver's door, open it, sit down, pull it shut. The way out is the same backwards.
# The keke has no door. A door that a wall blocks is left out, so nobody gets stuck.
const SEAT := {sedan = [.02, .38, .44], suv = [.08, .4, .62], bus = [.72, .42, .86]}; const WIDE := 1.15 # how far a door opens
var g: Node; var on := {} # {o, car, out, t, part, path, stand, seat}

func _init(game: Node): g = game
func seat(type: String) -> Array: return SEAT[type] if SEAT.has(type) else g.rides[type].seat
func spot(o) -> Vector2: return Vector2(seat(o.type)[0] + (.2 if SEAT.has(o.type) else 0.), o.hw + (.62 if SEAT.has(o.type) else .4)) # where one stands beside the driver's door
func world(o, e: Vector2) -> Vector2: return o.p + e.rotated(o.a)
func room_by(o) -> bool: var p := world(o, spot(o)); return not g.campus.inside(p.x, p.y) and g.campus.push(p, .34, g.near_rides()).distance_to(p) < .22 and absf(g.campus.floor_at(p.x, p.y) - o.z) < .7

func get_in(o: Dictionary):
	var c: Dictionary = g.car(o.type, o.c); g.add_child(c.g); if o.mat: Crash.dress(c, o.mat)
	var e: Vector2 = (g.pos - o.p).rotated(-o.a); var s := spot(o); var way := [g.pos]
	if e.y < s.y - .5: # round the nose or the tail
		var x: float = o.hl + .55 if e.x > -.3 else -o.hl - .55
		for q in [Vector2(x, signf(e.y) * (o.hw + .5) if absf(e.x) < o.hl + .4 else e.y), Vector2(x, o.hw + .55)]: way.append(world(o, q))
	way.append(world(o, s)); for i in range(1, way.size() - 1): if g.campus.push(way[i], .3, []).distance_to(way[i]) > .15: way = [g.pos, world(o, s)]; break
	o.gone = true; g.settle(o); place(c, o); on = {o = o, car = c, out = false, t = 0., part = "walk", path = way, a0 = g.face, s = 0.}; g.vel = Vector2.ZERO; g.air = false; g.hud.let_go()
func get_out():
	var d: Dictionary = g.drive; var o: Dictionary = d.o; o.p = g.pos; o.z = d.z; o.a = d.a; o.pitch = d.pit; g.drive = null; g.around_at = Vector2(1e9, 0)
	on = {o = o, car = d.car, out = true, t = 0., part = "open", path = [], a0 = o.a, s = 0.}; g.vel = Vector2.ZERO; g.hud.let_go()
func place(c: Dictionary, o): c.g.transform = Transform3D(Basis(Vector3.UP, o.a) * Basis(Vector3.BACK, o.pitch), Vector3(o.p.x, o.z, -o.p.y))
static func swing(c: Dictionary, k: float): if c.door: c.door.rotation.y = -WIDE * smoothstep(0., 1., k); c.door.visible = true

func step(dt: float) -> bool: # false when nobody is getting in or out
	if on.is_empty(): return false
	var o: Dictionary = on.o; var c: Dictionary = on.car; var m: Student = g.man; on.t += dt; var stand := world(o, spot(o)); var st := seat(o.type); var into := world(o, Vector2(st[0], st[1])); var has: bool = c.door != null; var side: float = o.a - PI / 2.; var fl: float = g.campus.floor_at(stand.x, stand.y); var deep: float = o.z + st[2]; var next := ""
	match on.part:
		"walk":
			var left := 2.7 * dt; var was: Vector2 = g.pos
			while left > 0. and on.path.size() > 1:
				var to: Vector2 = on.path[1]; var l: float = g.pos.distance_to(to); if l <= left: g.pos = to; left -= l; on.path.remove_at(1)
				else: g.pos = g.pos.move_toward(to, left); left = 0.
			var go: Vector2 = g.pos - was; if go.length() > .002: g.face = lerp_angle(g.face, go.angle(), minf(1., dt * 9.))
			g.z = g.campus.floor_at(g.pos.x, g.pos.y); m.animate(dt, 2.4, false, 0.); if on.path.size() < 2 or on.t > 6.: g.pos = stand; next = "open" if has else "sit"
		"open":
			var k := minf(1., on.t / .5); swing(c, k)
			if on.out: seated(1., into, deep, o.a); next = "sit" if k >= 1. or not has else ""
			else: g.face = lerp_angle(g.face, side, minf(1., dt * 10.)); g.pos = stand - Vector2.from_angle(side) * .22 * sin(k * PI); m.animate(dt, 0., false, 0.); m.reach(sin(minf(1., k * 1.3) * PI)); next = "sit" if k >= 1. else ""
		"sit":
			var k := minf(1., on.t / (.85 if not on.out else .75)); var f := smoothstep(0., 1., 1. - k if on.out else k)
			m.animate(dt, .7 * sin(k * PI), false, 0.); g.pos = stand.lerp(into, f); g.face = lerp_angle(side if not on.out else o.a - PI * .5, o.a, smoothstep(.1, .8, f)); m.sit(f); g.z = lerpf(fl, deep - m.hips() + .07, smoothstep(.25, 1., f)); next = "shut" if k >= 1. else ""
		"shut":
			var k := minf(1., on.t / .42); swing(c, 1. - k)
			if on.out: g.face = lerp_angle(g.face, o.a + PI / 2. - PI, minf(1., dt * 6.)); g.pos = stand; g.z = fl; m.animate(dt, 0., false, 0.); m.reach(sin(k * PI) * .8)
			else: seated(1., into, deep, o.a)
			next = "done" if k >= 1. or not has else ""
	if next == "": return true
	if next == "open": sound(1.25)
	if next == "shut" and has: sound(.95)
	on.part = next; on.t = 0.
	if next == "done": end()
	return true
func sound(p: float): g.fx.door.pitch_scale = p; g.fx.door.volume_db = -9.; g.fx.door.play()
func seated(k: float, into: Vector2, deep: float, a: float): g.man.animate(0., 0., false, 0.); g.man.sit(k); g.pos = into; g.face = a; g.z = deep - g.man.hips() + .07
func end():
	var q := on; on = {}
	if q.out: q.car.g.queue_free(); q.o.gone = false; g.settle(q.o); g.crash.show(q.o); g.around_at = Vector2(1e9, 0); g.pos = world(q.o, spot(q.o)); g.pos = g.campus.push(g.pos, .42, g.near_rides()); g.z = g.campus.floor_at(g.pos.x, g.pos.y); g.face = q.o.a + PI / 2.; return
	g.start_drive(q.o, q.car)
func cancel(): # travelling, or a message from the game that cannot wait
	if on.is_empty(): return
	var q := on; on = {}; q.car.g.queue_free(); q.o.gone = false; g.settle(q.o); g.around_at = Vector2(1e9, 0)
