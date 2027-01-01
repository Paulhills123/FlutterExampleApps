class_name Campus
# Heights, walls and names. Map coordinates: x east, y north, in metres. In 3D a point is (x, height, -y).
var d: Dictionary
var z: PackedFloat32Array
var segs: PackedFloat32Array
var tops: PackedFloat32Array # how high each wall stands, 0 where it is too high to cross
var start: PackedInt32Array
var items: PackedInt32Array
var solid: PackedByteArray
var stands: Array
var near := {}
var hx: int; var hy: int; var hs: float; var gx0: float; var gy0: float
var gw: int; var gh: int; var gs: float; var rw: int; var rh: int; var rs: float

func _init(path := "res://data.bin"):
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD); d = f.get_var()
	z = d.z; segs = d.segs; tops = d.tops; start = d.start; items = d.items; solid = d.solid; stands = d.stands
	hx = d.hx; hy = d.hy; hs = d.hs; gx0 = d.gx0; gy0 = d.gy0; gw = d.gw; gh = d.gh; gs = d.GS; rw = d.rw; rh = d.rh; rs = d.RS
	for b in d.buildings: # sorted into 150 m squares, so that finding the nearest one is quick
		var k := Vector2i(floori(b.x / 150.), floori(b.y / 150.)); if not near.has(k): near[k] = []
		near[k].append(b)
	for r in d.roads:
		var q := Rect2(r.p[0], r.p[1], 0, 0); for i in range(0, r.p.size(), 2): q = q.expand(Vector2(r.p[i], r.p[i + 1]))
		r.box = q.grow(9.)
	for s in stands:
		var r := Rect2(s.a[0], s.a[1], 0, 0)
		for l in [s.a, s.b]:
			for i in range(0, l.size(), 2): r = r.expand(Vector2(l[i], l[i + 1]))
		s.box = r

# ground height, matching the terrain triangles
func height(x: float, y: float) -> float:
	var u := clampf((x - gx0) / hs, 0., hx - 1.001); var v := clampf((gy0 - y) / hs, 0., hy - 1.001); var j := int(u); var i := int(v); u -= j; v -= i
	var k := i * hx + j; var b := z[k + hx]; var e := z[k + 1]
	if u + v <= 1.: return (z[k] + u * (e - z[k]) + v * (b - z[k])) * .1
	var c := z[k + hx + 1]; return (c + (1. - u) * (b - c) + (1. - v) * (e - c)) * .1

# 0 bare earth, 1 road or paved, 2 inside a building, 3 grass
var room = null # the rooms one is in, see rooms.gd
func solid_at(p: Vector2) -> int: var i := int((p.x - gx0) / rs); var j := int((gy0 - p.y) / rs); return 0 if i < 0 or j < 0 or i >= rw or j >= rh else solid[j * rw + i]
func kind(x: float, y: float) -> int:
	if room and room.inside(Vector2(x, y)): return 1
	var i := int((x - gx0) / rs); var j := int((gy0 - y) / rs)
	return 0 if i < 0 or j < 0 or i >= rw or j >= rh else solid[j * rw + i]

func inside(x: float, y: float) -> bool: return kind(x, y) == 2

func floor_at(x: float, y: float) -> float:
	if room and room.inside(Vector2(x, y)): return room.floor_at(Vector2(x, y), room.g.z)
	var h := height(x, y) + (.14 if kind(x, y) == 1 else 0.); var p := Vector2(x, y)
	for s in stands: if s.box.has_point(p): h = maxf(h, stand(s, p))
	return h

# stadium steps
func stand(s: Dictionary, p: Vector2) -> float:
	var a: PackedFloat32Array = s.a; var b: PackedFloat32Array = s.b
	for i in range(0, a.size() - 2, 2):
		var q := [Vector2(a[i], a[i + 1]), Vector2(a[i + 2], a[i + 3]), Vector2(b[i + 2], b[i + 3]), Vector2(b[i], b[i + 1])]
		if not Geometry2D.is_point_in_polygon(p, PackedVector2Array(q)): continue
		var u := absf((p - q[0]).cross((q[1] - q[0]).normalized())); var v := absf((p - q[3]).cross((q[2] - q[3]).normalized()))
		return s.z + s.h0 + s.dh * minf(s.k - 1, floorf(u / maxf(u + v, .01) * s.k))
	return -1e9

func buildings_near(p: Vector2) -> Array:
	var l := []; var k := Vector2i(floori(p.x / 150.), floori(p.y / 150.))
	for i in [-1, 0, 1]: for j in [-1, 0, 1]: l.append_array(near.get(k + Vector2i(i, j), []))
	return l

# moves a round body out of walls, posts and trunks, and out of parked vehicles (boxes)
func push(p: Vector2, r: float, boxes: Array) -> Vector2:
	if room and room.inside(p, .4): return room.push(p, r)
	var i := int((p.x - gx0) / gs); var j := int((gy0 - p.y) / gs)
	if i < 0 or j < 0 or i >= gw or j >= gh: return p
	var c := j * gw + i
	for pass_no in 2:
		for n in range(start[c], start[c + 1]):
			var k := items[n] * 5; var ax := segs[k]; var ay := segs[k + 1]; var dx := segs[k + 2] - ax; var dy := segs[k + 3] - ay; var w := segs[k + 4]
			var t := clampf(((p.x - ax) * dx + (p.y - ay) * dy) / maxf(dx * dx + dy * dy, 1e-6), 0., 1.)
			var ex := p.x - ax - dx * t; var ey := p.y - ay - dy * t; var q := r if w == 0. else w + (r - .3 if r > .6 else 0.); var l := ex * ex + ey * ey
			if l < q * q and l > 1e-9: l = sqrt(l); p.x += ex / l * (q - l); p.y += ey / l * (q - l)
		for o in boxes:
			if o.gone: continue
			var e: Vector2 = (p - o.p).rotated(-o.a); var n2 := Vector2(clampf(e.x, -o.hl, o.hl), clampf(e.y, -o.hw, o.hw)); var f := e - n2; var l := f.length()
			if l >= r: continue
			if l > 1e-4: p += (f / l * (r - l)).rotated(o.a)
			else: # already inside: leave by the nearest side
				var sx: float = o.hl + r - absf(e.x); var sy: float = o.hw + r - absf(e.y)
				p += (Vector2(signf(e.x) * sx, 0) if sx < sy else Vector2(0, (signf(e.y) if e.y != 0. else 1.) * sy)).rotated(o.a)
	return p

# the first wall in front, if it is low enough to cross: {d distance, h height}
func hurdle(p: Vector2, dir: Vector2, reach: float) -> Dictionary:
	var best := {}; var q := p + dir * reach
	for k in walls_at(p):
		if segs[k * 5 + 4] > 0.: continue
		var x = Geometry2D.segment_intersects_segment(p, q, Vector2(segs[k * 5], segs[k * 5 + 1]), Vector2(segs[k * 5 + 2], segs[k * 5 + 3])); if x == null: continue
		var l: float = p.distance_to(x); if best.is_empty() or l < best.d: best = {d = l, h = tops[k] if tops[k] > 0. else 99.}
	return best
func only_low(p: Vector2, q: Vector2) -> bool: # nothing high between two points
	for k in walls_at(p): if tops[k] == 0. and segs[k * 5 + 4] == 0. and Geometry2D.segment_intersects_segment(p, q, Vector2(segs[k * 5], segs[k * 5 + 1]), Vector2(segs[k * 5 + 2], segs[k * 5 + 3])) != null: return false
	return true
func walls_at(p: Vector2) -> PackedInt32Array:
	var i := int((p.x - gx0) / gs); var j := int((gy0 - p.y) / gs); if i < 0 or j < 0 or i >= gw or j >= gh: return PackedInt32Array()
	return items.slice(start[j * gw + i], start[j * gw + i + 1])
