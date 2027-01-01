# Packs the people of the campus (made by tools/build_student.py ... man1, man2, ...) into small files for the phone.
# Run: godot --headless --path android -s build_crowd.gd -- <folder with crowd_*.bin>
#   models/crowd_man1_0.res   the near shape, about 3000 triangles     models/crowd_man1_1.res   the far shape, about 1500
#   models/crowd_man1.png     the picture                              models/crowd.dat          every movement, as bone turns
extends SceneTree
const WHO := ["man1", "man2", "man3", "woman1", "woman2"]
func _init():
	var dir := OS.get_cmdline_user_args()[0]; var all := {}
	for w in WHO:
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/crowd_%s.json" % [dir, w])); var f := FileAccess.open("%s/crowd_%s.bin" % [dir, w], FileAccess.READ); var v := int(info.v)
		var p := f.get_buffer(v * 12).to_vector3_array(); var n := f.get_buffer(v * 12).to_vector3_array(); var u := f.get_buffer(v * 8).to_vector2_array(); var b := f.get_buffer(v * 8).to_vector2_array()
		var ix := f.get_buffer(int(info.i) * 4).to_int32_array(); var rows := f.get_buffer(int(info.rows) * int(info.bones) * 48)
		for i in range(0, ix.size(), 3): var k := ix[i]; ix[i] = ix[i + 1]; ix[i + 1] = k # the engine wants the other side round
		var im := ImporterMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = b; a[Mesh.ARRAY_INDEX] = ix
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); im.generate_lods(60., 25., []); var c := im.get_surface_lod_count(0); var sizes := []; for l in c: sizes.append(im.get_surface_lod_indices(0, l).size() / 3)
		print(w, " ", ix.size() / 3, " -> ", sizes)
		var first := ix
		for q in [[0, 3400], [1, 1500]]:
			var best := first
			if q[0] == 1: a[Mesh.ARRAY_INDEX] = first; im = ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); im.generate_lods(120., 0., []); c = im.get_surface_lod_count(0) # the far shape is made from the near one
			for l in c: var t := im.get_surface_lod_indices(0, l); if absi(t.size() / 3 - q[1]) < absi(best.size() / 3 - q[1]): best = t
			var P := p
			if q[0] == 1 and best.size() < 2700: var r := joined(p, u, first); P = r[0]; best = r[1] # the engine's own way ruins faces that have many separate parts
			first = best; ResourceSaver.save(tight(P, n, u, b, best), "res://models/crowd_%s_%d.res" % [w, q[0]], ResourceSaver.FLAG_COMPRESS)
		var half := PackedByteArray(); half.resize(rows.size() / 2); for i in rows.size() / 4: half.encode_half(i * 2, rows.decode_float(i * 4))
		all[w] = {rows = int(info.rows), wide = int(info.bones) * 3, data = half, clips = info.clips}
		DirAccess.copy_absolute("%s/crowd_%s.png" % [dir, w], ProjectSettings.globalize_path("res://models/crowd_%s.png" % w))
	var o := FileAccess.open_compressed("res://models/crowd.dat", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); o.store_var(all); o.close(); quit()
func tight(p, n, u, b, ix: PackedInt32Array) -> ArrayMesh: # keep only the corners this version uses
	var at := {}; var P := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var B := PackedVector2Array(); var I := PackedInt32Array()
	for i in ix:
		if not at.has(i): at[i] = P.size(); P.append(p[i]); N.append(n[i]); U.append(u[i]); B.append(b[i])
		I.append(at[i])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_TEX_UV2] = B; a[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.custom_aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 2, 2)); print("   ", P.size(), " points ", I.size() / 3, " triangles"); return m

# a simpler shape: corners that fall in the same small cube become one. Corners of different parts of the picture stay apart but share the place, so no gaps show.
func joined(p: PackedVector3Array, u: PackedVector2Array, ix: PackedInt32Array) -> Array:
	var root := {}; for i in ix: root[i] = i
	var find := func(x):
		while root[x] != x: x = root[x]
		return x
	for i in range(0, ix.size(), 3): root[find.call(ix[i])] = find.call(ix[i + 1]); root[find.call(ix[i + 1])] = find.call(ix[i + 2])
	var size := .02; var out := []
	while true:
		var cell := func(v: Vector3): return Vector3i((v / (size * (.62 if v.y > 1.38 else 1.))).floor()) + Vector3i(0, 1000 if v.y > 1.38 else 0, 0)
		var mid := {}; var one := {}; var to := {}; var P := p.duplicate()
		for i in root: var k = cell.call(p[i]); if not mid.has(k): mid[k] = [Vector3.ZERO, 0]
		for i in root: var k = cell.call(p[i]); mid[k][0] += p[i]; mid[k][1] += 1
		for i in root:
			var k = cell.call(p[i]); var m: Vector3 = mid[k][0] / mid[k][1]; var q := [k, find.call(i)]; if not one.has(q) or p[i].distance_to(m) < p[one[q]].distance_to(m): one[q] = i
		for i in root: var k = cell.call(p[i]); to[i] = one[[k, find.call(i)]]; P[to[i]] = mid[k][0] / mid[k][1]
		var I := PackedInt32Array()
		for i in range(0, ix.size(), 3):
			var a: int = to[ix[i]]; var b: int = to[ix[i + 1]]; var c: int = to[ix[i + 2]]; if P[a] != P[b] and P[b] != P[c] and P[a] != P[c]: I.append_array([a, b, c])
		out = [P, I]; if I.size() < 4500: break
		size *= 1.12
	return out
