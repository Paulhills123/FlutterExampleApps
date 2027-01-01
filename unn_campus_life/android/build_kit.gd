extends SceneTree
# Packs build_src/kit.json (made by tools/build_kit.py) into models/kit_*.res. Run: godot --headless --path android -s build_kit.gd
func _init():
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://build_src/kit.json"))
	for k in d:
		var q: Dictionary = d[k]; var a := []; a.resize(Mesh.ARRAY_MAX); var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var c := PackedColorArray(); var i := PackedInt32Array()
		for p in q.v: v.append(Vector3(p[0], p[1], p[2])); c.append(Color(1, 1, 1, 210. / 255.)) # surface 10: a picture, see shaders/room.gdshader
		for p in q.n: n.append(Vector3(p[0], p[1], p[2]))
		for p in q.u: u.append(Vector2(p[0], p[1]))
		for p in range(0, q.i.size(), 3): i.append_array([int(q.i[p]), int(q.i[p + 2]), int(q.i[p + 1])]) # the other winding
		a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = i
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); print(k, " ", ResourceSaver.save(m, "res://models/kit_%s.res" % k, ResourceSaver.FLAG_COMPRESS), " ", m.get_aabb())
	quit()
