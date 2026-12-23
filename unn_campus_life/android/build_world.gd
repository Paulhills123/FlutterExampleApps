# Packs build_src/ (made by tools/export_android.js) into world.scn and data.bin, which the phone can load quickly.
# Run: godot --headless --path android -s build_world.gd
extends SceneTree

var bin: FileAccess
var mats := {}

func _init():
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://build_src/world.json"))
	bin = FileAccess.open("res://build_src/world.bin", FileAccess.READ)
	var root := Node3D.new(); root.name = "World"
	var group := {}
	for n in ["land", "main", "fine", "lay", "props", "sign", "far", "near", "other"]:
		var g := Node3D.new(); g.name = n; root.add_child(g); g.owner = root; group[n] = g
	var trees := {}; var rides := {}
	for m in doc.meshes:
		var part: String = m.name.get_slice("_", 0); var mesh := shape(m)
		if part == "tree": trees[int(m.name.get_slice("_", 1))] = mesh; continue
		if part == "ride": rides[m.name.trim_prefix("ride_")] = mesh; continue
		var o := MeshInstance3D.new(); o.name = m.name; o.mesh = mesh
		var mat := "world"
		match part:
			"land", "lay": mat = part
			"far": mat = "leaf"
			"sign": mat = "sign%d" % int(m.pic)
			"wires": mat = "wire"
			"hills": mat = "hills"
		o.material_override = material(mat)
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if part in ["main", "props"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var g: Node3D = group.get(part, group.other); g.add_child(o); o.owner = root
	# near trees are set out by the game itself: a machine without a screen cannot store them inside the scene
	var sets := []; var n := 0
	for key in doc.trees:
		var a: Array = doc.trees[key]; var c := a.size() / 9; var mid := Vector3.ZERO; var out := PackedFloat32Array()
		for i in c: mid += Vector3(a[i * 9], a[i * 9 + 1], a[i * 9 + 2]) / c
		for i in c:
			var j: int = i * 9; var b := Basis(Vector3.UP, a[j + 3]).scaled_local(Vector3(a[j + 4], a[j + 5], a[j + 4])); var o := Vector3(a[j], a[j + 1], a[j + 2]) - mid
			out.append_array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z, pow(a[j + 6], .4545), pow(a[j + 7], .4545), pow(a[j + 8], .4545), 1.])
		sets.append([int(key.get_slice("_", 2)), mid, out]); n += 1
	for k in trees: ResourceSaver.save(trees[k], "res://models/tree_%d.res" % k, ResourceSaver.FLAG_COMPRESS)
	material("leaf_near")
	var p := PackedScene.new(); p.pack(root); print("world ", ResourceSaver.save(p, "res://world.scn", ResourceSaver.FLAG_COMPRESS), " trees sets ", n)
	for k in rides: ResourceSaver.save(rides[k], "res://models/%s.res" % k, ResourceSaver.FLAG_COMPRESS)
	var d := {trees = sets}
	for k in ["rides", "parked", "gw", "gh", "GS", "rw", "rh", "RS", "hx", "hy", "hs", "gx0", "gy0", "extra", "places", "sc", "benches", "stalls", "flags"]: d[k] = doc[k]
	d.z = PackedFloat32Array(doc.z); d.segs = PackedFloat32Array(doc.segs); d.start = PackedInt32Array(doc.start); d.items = PackedInt32Array(doc.items)
	var l := PackedVector3Array(); for q in doc.lamps: l.append(Vector3(q[0], q[2], -q[1]))
	d.lamps = l; d.solid = FileAccess.get_file_as_bytes("res://build_src/solid.bin")
	for s in doc.stands: s.a = PackedFloat32Array(s.a); s.b = PackedFloat32Array(s.b)
	d.stands = doc.stands
	for b in doc.buildings: b.r = PackedFloat32Array(b.r)
	d.buildings = doc.buildings
	for r in doc.roads: r.p = PackedFloat32Array(r.p)
	d.net = network(doc.roads); d.tops = PackedFloat32Array(doc.tops)
	d.roads = doc.roads.filter(func(r): return r.n != "").map(func(r): return {n = r.n, p = r.p})
	var f := FileAccess.open_compressed("res://data.bin", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); f.store_var(d); f.close()
	print("triangles ", doc.tris); quit()

# every road joined at its crossings, for people on foot and traffic: points, and per stretch [from, to, width, surface, one way, on the main network]
func network(roads: Array) -> Dictionary:
	var pts := PackedVector2Array(); var at := {}; var e := []
	for r in roads:
		var last := -1
		for i in range(0, r.p.size(), 2):
			var p := Vector2(r.p[i], r.p[i + 1]); var k := Vector2i(roundi(p.x * 10.), roundi(p.y * 10.))
			if not at.has(k): at[k] = pts.size(); pts.append(p)
			if last >= 0 and last != at[k]: e.append([last, at[k], r.w, r.s, r.one])
			last = at[k]
	var uses := {}
	for q in e: for j in 2: uses[q[j]] = uses.get(q[j], 0) + 1
	for n in uses: # a road that stops just short of another one is joined to it
		if uses[n] > 1: continue
		var best := 9.; var hit := []
		for q in e:
			if n == q[0] or n == q[1]: continue
			var c := Geometry2D.get_closest_point_to_segment(pts[n], pts[q[0]], pts[q[1]]); var l := c.distance_to(pts[n]); if l < best: best = l; hit = [q, c]
		if hit.is_empty(): continue
		var q: Array = hit[0]; var m := pts.size(); pts.append(hit[1]); e.append([m, q[1], q[2], q[3], q[4]]); q[1] = m; e.append([n, m, 4.5, q[3], false])
	var root := range(pts.size()); var find := func(x):
		while root[x] != x: x = root[x]
		return x
	for q in e: if q[2] >= 4.4 and q[3] < 2: root[find.call(q[0])] = find.call(q[1])
	var size := {}
	for q in e: if q[2] >= 4.4 and q[3] < 2: var k = find.call(q[0]); size[k] = size.get(k, 0.) + pts[q[0]].distance_to(pts[q[1]])
	var main = null
	for k in size: if main == null or size[k] > size[main]: main = k
	var out := PackedFloat32Array()
	for q in e: out.append_array([q[0], q[1], q[2], q[3], float(q[4]), float(q[2] >= 4.4 and q[3] < 2 and find.call(q[0]) == main)])
	print("network ", pts.size(), " points ", e.size(), " stretches, main part ", roundi(size[main]), " m"); return {p = pts, e = out}

func material(k: String) -> Material:
	if mats.has(k): return mats[k]
	var path := "res://art/%s.tres" % k; var m: Material
	if k.begins_with("sign") or k == "wire":
		var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; s.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		if k == "wire": s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = Color(.1, .1, .1)
		else: s.albedo_texture = load("res://art/%s.png" % k)
		m = s
	else:
		var s := ShaderMaterial.new(); s.shader = load("res://shaders/%s.gdshader" % ("leaf" if k.begins_with("leaf") else k))
		match k:
			"world": s.set_shader_parameter("walls", load("res://art/walls.png")); s.set_shader_parameter("close", load("res://art/close.png"))
			"land": s.set_shader_parameter("photo", load("res://art/ground.jpg")); s.set_shader_parameter("close", load("res://art/close.png"))
			"lay": s.set_shader_parameter("close", load("res://art/close.png"))
			"leaf", "leaf_near": s.set_shader_parameter("leaves", load("res://art/leaves.png")); s.set_shader_parameter("sway", .035 if k == "leaf_near" else 0.)
		m = s
	ResourceSaver.save(m, path); m = load(path); mats[k] = m; return m

func shape(m: Dictionary) -> ArrayMesh:
	bin.seek(int(m.at)); var v := int(m.v); var a := []; a.resize(Mesh.ARRAY_MAX); var mesh := ArrayMesh.new()
	a[Mesh.ARRAY_VERTEX] = bin.get_buffer(v * 12).to_vector3_array()
	if m.name == "wires": mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, a); return mesh
	a[Mesh.ARRAY_NORMAL] = bin.get_buffer(v * 12).to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = bin.get_buffer(v * 8).to_vector2_array()
	a[Mesh.ARRAY_COLOR] = bin.get_buffer(v * 16).to_color_array(); a[Mesh.ARRAY_INDEX] = bin.get_buffer(int(m.i) * 4).to_int32_array()
	# far trees and near trees bake a tint, everything else keeps its layer number in alpha
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return mesh
