class_name Life extends Node3D
# Birds, drifting leaves, dust and flags.
var g: Node; var dust: MultiMesh; var next := 0; var leaves: MultiMeshInstance3D; var last := 0.

func some(mesh: Mesh, n: int, kind: int) -> MultiMeshInstance3D:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = mesh; m.instance_count = n
	var o := MultiMeshInstance3D.new(); o.multimesh = m; o.material_override = look(kind); o.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 1500, 8000)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); return o
func look(kind: int) -> ShaderMaterial: var s := ShaderMaterial.new(); s.shader = load("res://shaders/%s.gdshader" % ("dust" if kind == 2 else "life")); s.set_shader_parameter("kind", kind); return s
func shape(v: Array, uv := []) -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in v.size(): s.set_color(Color.WHITE); s.set_normal(Vector3.UP); s.set_uv(uv[i] if uv else Vector2.ZERO); s.add_vertex(v[i])
	return s.commit()

func _init(game: Node):
	g = game; var rng := RandomNumberGenerator.new(); rng.seed = 3
	var L := func(x, y, z): return Vector3(x, y, z)
	var bird := shape([L.call(0, 0, .28), L.call(.07, 0, -.05), L.call(-.07, 0, -.05), L.call(.07, 0, -.05), L.call(.12, 0, -.34), L.call(-.12, 0, -.34), L.call(.07, 0, -.05), L.call(-.12, 0, -.34), L.call(-.07, 0, -.05), L.call(.05, 0, .12), L.call(.42, 0, .14), L.call(.05, 0, -.1), L.call(.42, 0, .14), L.call(.42, 0, -.06), L.call(.05, 0, -.1), L.call(.42, 0, .14), L.call(.85, 0, -.06), L.call(.42, 0, -.06), L.call(-.05, 0, .12), L.call(-.05, 0, -.1), L.call(-.42, 0, .14), L.call(-.42, 0, .14), L.call(-.05, 0, -.1), L.call(-.42, 0, -.06), L.call(-.42, 0, .14), L.call(-.42, 0, -.06), L.call(-.85, 0, -.06)])
	var b := some(bird, 22, 0); var c: Array = g.campus.d.sc
	for i in 22: # white egrets in a loose flock, and dark kites that glide high up
		var kite := i >= 18; b.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (1.5 if kite else .8)), Vector3.ZERO)); b.multimesh.set_instance_color(i, Color(.17, .13, .1) if kite else Color(.93, .92, .88)); b.multimesh.set_instance_custom_data(i, Color(rng.randf_range(26, 70), rng.randf_range(38, 62), rng.randf() * 6., 7.) if kite else Color(48. + rng.randf() * 9., 15. + rng.randf() * 7., 1. + rng.randf() * .55, 9.))
	b.name = "birds"
	var quad := [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]; var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]
	leaves = some(shape(quad.map(func(q): return q * Vector3(.035, 1, .06)), uv), 46, 1)
	for i in 46: leaves.multimesh.set_instance_transform(i, Transform3D.IDENTITY); leaves.multimesh.set_instance_color(i, [Color(.62, .5, .2), Color(.45, .5, .2), Color(.55, .33, .16)][i % 3]); leaves.multimesh.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var d := some(shape(quad, uv), 40, 2); dust = d.multimesh; for i in 40: dust.set_instance_transform(i, Transform3D.IDENTITY); dust.set_instance_custom_data(i, Color(-99, 1, 1, 0))
	for q in g.campus.d.flags: # green, white, green
		var v := []; var u := []; var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 12: for t in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: var x: float = (i + t[0]) / 12.; s.set_color(Color(.93, .94, .92) if i / 4 == 1 else Color(.03, .5, .28)); s.set_normal(Vector3.BACK); s.set_uv(Vector2(x, 0)); s.add_vertex(Vector3(x * 2.7, -t[1] * 1.5, 0))
		var o := MeshInstance3D.new(); o.mesh = s.commit(); o.material_override = look(3); o.position = Vector3(q[0], q[2], -q[1]); o.visibility_range_end = 260.; o.custom_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6)); add_child(o)

func puff(p: Vector2, z: float, size: float, strength := .3): # dust only rises from bare earth
	if g.weather.wet > .3: return # no dust from wet ground
	if g.campus.kind(p.x, p.y) == 1 and strength < .5: strength *= .25
	next = (next + 1) % 40; dust.set_instance_transform(next, Transform3D(Basis.IDENTITY, Vector3(p.x, z, -p.y))); dust.set_instance_color(next, Color(.72, .5, .36)); dust.set_instance_custom_data(next, Color(g.clock, size, randf_range(.7, 1.3), strength))

func step(dt: float):
	leaves.visible = g.level > 0 and g.mode != 2; var b: Node3D = get_node("birds"); var home := Vector3(g.pos.x, g.z, -g.pos.y); b.visible = g.time < 3 and g.weather.rain < .3
	if b.position.distance_squared_to(home) > 90000.: b.position = home
	last += dt; if last < .09 or g.level == 0: return
	last = 0.; var d = g.drive
	if d and absf(d.v) > 4. and g.campus.kind(g.pos.x, g.pos.y) != 1: puff(g.pos - Vector2.from_angle(d.a) * d.o.hl * signf(d.v), d.z, minf(2.4, absf(d.v) * .16), .4)
	elif not d and g.vel.length() > 4.5 and not g.air: puff(g.pos, g.z - .1, .5, .16)
	if g.traffic: for r in g.traffic.rides: if r.dist < 70. and r.v > 3. and randf() < .4 and g.traffic.net.E[r.edge * 6 + 3] == 1.: puff(r.p - Vector2.from_angle(r.a) * r.hl, r.z, r.v * .2, .34)
