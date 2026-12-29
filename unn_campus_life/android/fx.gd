class_name Fx extends Node3D
# The finishing of the picture: glow round lamps, cones of light in rain and dust, soft dark patches under cars and people, the scene mirrored in
# a wet road, colours balanced between blue shade and warm light, and what flies about in a crash. Each kind is one draw.
# The seven steps come from a short film the player sent: many copies, rough surfaces, clear coat, mirrored road, glowing lamps, light in the air, colour balance.
const LAMPS := 90; const BLOBS := 64; const BITS := 220
var g: Node; var glow: MultiMesh; var fixed: MultiMesh; var fixed_o: MultiMeshInstance3D; var glow_o: MultiMeshInstance3D; var blob: MultiMesh; var bits: MultiMesh; var bits_o: MultiMeshInstance3D; var next := 0; var last_bit := -99.; var lamps_at := Vector2(1e9, 0)
var view: SubViewport; var eye: Camera3D; var lay: ShaderMaterial; var shake := 0.; var smoke := [] # smoke: [vehicle, seconds left, wait]
var crash: AudioStreamPlayer; var door: AudioStreamPlayer; var rng := RandomNumberGenerator.new()

func many(mesh: Mesh, n: int, file: String, order := 0) -> MultiMeshInstance3D:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = mesh; m.instance_count = n; m.visible_instance_count = 0
	var o := MultiMeshInstance3D.new(); o.multimesh = m; var s := ShaderMaterial.new(); s.shader = load("res://shaders/%s.gdshader" % file); s.render_priority = order; o.material_override = s; o.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 1500, 8000)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); return o
func _init(game: Node):
	g = game; var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: s.set_color(Color.WHITE); s.set_uv(Vector2(q[0] * .5 + .5, q[1] * .5 + .5)); s.set_normal(Vector3.UP); s.add_vertex(Vector3(q[0], 0, q[1]))
	var quad := s.commit(); blob = many(quad, BLOBS, "blob", -1).multimesh; fixed_o = many(quad, LAMPS * 3, "glow", 2); fixed = fixed_o.multimesh; glow_o = many(quad, 60, "glow", 2); glow = glow_o.multimesh; bits_o = many(quad, BITS, "bits"); bits = bits_o.multimesh; bits.visible_instance_count = BITS; bits_o.visible = false
	for i in BITS: bits.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, -999, 0))); bits.set_instance_custom_data(i, Color(-99, 0, 0, 0))
	view = SubViewport.new(); view.size = Vector2i(64, 64); view.transparent_bg = true; view.render_target_update_mode = SubViewport.UPDATE_DISABLED; view.msaa_3d = Viewport.MSAA_DISABLED; view.positional_shadow_atlas_size = 0; add_child(view)
	eye = Camera3D.new(); eye.near = .3; eye.far = 160.; eye.cull_mask = 1; view.add_child(eye); var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.6, .62, .66); e.ambient_light_energy = .7; eye.environment = e
	lay = load("res://art/lay.tres")
	for n in ["crash", "door"]: var a := AudioStreamPlayer.new(); a.stream = load("res://sound/%s.wav" % n); add_child(a); set(n, a)
func _ready():
	lay.set_shader_parameter("mirror", view.get_texture())
	for n in ["land", "lay", "fine", "near", "sign", "other"]: for m in g.world.get_node(n).get_children(): if m is VisualInstance3D: m.layers = 2 # left out of the mirror
	for o in [glow_o, fixed_o]: o.layers = 1
	for o in find_children("*", "MultiMeshInstance3D", false, false): if o != glow_o and o != fixed_o: o.layers = 2

# ---------- quality
func set_level(l: int):
	RenderingServer.global_shader_parameter_set("rich", 1. if l > 1 else 0.); g.env.glow_enabled = l > 2; g.env.adjustment_enabled = true
	g.env.glow_intensity = .55; g.env.glow_strength = 1.; g.env.glow_bloom = 0.; g.env.glow_hdr_threshold = .92; g.env.glow_hdr_scale = 1.6; g.env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE; for i in 7: g.env.set_glow_level(i, [0., .6, 1., .7, .3, 0., 0.][i])
func grade(up: float, thick: float, rain: float, haze: float): # colour balance through the day: warm and rich at the ends of the day, clean at noon, cool at night
	var low := smoothstep(28., 4., up) * smoothstep(-9., 1., up); g.env.adjustment_contrast = lerpf(1.06, 1.03, maxf(rain, haze)); g.env.adjustment_saturation = 1.04 + .08 * low - .12 * thick - .1 * haze; g.env.adjustment_brightness = 1.02 + .06 * smoothstep(0., -8., up)
	fixed_o.material_override.set_shader_parameter("haze", haze); glow_o.material_override.set_shader_parameter("haze", haze)

# ---------- each picture
func step(dt: float):
	var on: bool = g.dim and g.mode != 2 or g.dim and g.level > 1; fixed_o.visible = on; if on and lamps_at.distance_squared_to(g.pos) > 625.: street()
	var n := 0; var b := 0; var pos: Vector2 = g.pos; var C: Campus = g.campus
	if not g.indoors: for r in g.traffic.close:
		if r.dist > 90.: continue
		var c := Vector2.from_angle(r.a); var pit: float = g.drive.pit if g.drive and r == g.traffic.mine else r.get("pit") if r is Traffic.Ride else 0.; var z: float = g.drive.z if g.drive and r == g.traffic.mine else r.z; var B := Basis(Vector3.UP, r.a) * Basis(Vector3.BACK, pit)
		if b < BLOBS and r.dist < 70.: blob.set_instance_transform(b, Transform3D(B.scaled_local(Vector3(r.hl * 1.12, 1, r.hw * 1.22)), Vector3(r.p.x, z + .03, -r.p.y))); blob.set_instance_color(b, Color(0, 0, 0, .72)); blob.set_instance_custom_data(b, Color(1, 0, 0, 0)); b += 1
		if g.dim and n < 54 and not (r is Traffic.Ride and r.dead):
			var face := c.dot((Vector2(g.cam.position.x, -g.cam.position.z) - r.p).normalized()); var up := Vector3(0, .72 if r.type != "keke" else .9, 0)
			for s in ([-.62, .62] if r.type != "keke" else [0.]):
				var h: Vector2 = r.p + (c * r.hl * .98) + c.orthogonal() * s; if face > 0.: put(n, Vector3(h.x, z + up.y, -h.y), 0., .5 + face * .6, .25 + face * 1.1, Color(1., .93, .78)); n += 1
				h = r.p - c * r.hl + c.orthogonal() * s * 1.1; if face < 0.: put(n, Vector3(h.x, z + up.y + .1, -h.y), 0., .38, .7, Color(1., .1, .06)); n += 1
			if r.dist < 60. and r != g.traffic.mine: var q: Vector2 = r.p + c * (r.hl + 5.5); glow.set_instance_transform(n, Transform3D(B.scaled_local(Vector3(6.5, 1, 2.6)), Vector3(q.x, C.height(q.x, q.y) + .2, -q.y))); glow.set_instance_color(n, Color(1., .93, .78)); glow.set_instance_custom_data(n, Color(2, 1, .3, 0)); n += 1
	glow.visible_instance_count = n; glow_o.visible = n > 0
	if g.level > 0 or true:
		if not g.indoors: for o in g.near_rides(): if o is Dictionary and not o.gone and b < BLOBS: blob.set_instance_transform(b, Transform3D((Basis(Vector3.UP, o.a) * Basis(Vector3.BACK, o.pitch)).scaled_local(Vector3(o.hl * 1.12, 1, o.hw * 1.22)), Vector3(o.p.x, o.z + .03, -o.p.y))); blob.set_instance_color(b, Color(0, 0, 0, .72)); blob.set_instance_custom_data(b, Color(1, 0, 0, 0)); b += 1
		if not g.drive and g.mode == 0: b = foot(b, pos, C.floor_at(pos.x, pos.y), clampf(1. - (g.z - C.floor_at(pos.x, pos.y)) * .5, .1, 1.))
		for s in g.people.folk: if s.far < 34. and b < BLOBS: b = foot(b, s.p, s.z, 1.)
		for s in g.people.guests: if s.far < 34. and b < BLOBS: b = foot(b, s.p, s.z, 1.)
	blob.visible_instance_count = b
	if bits_o.visible and g.clock - last_bit > 8.: bits_o.visible = false
	for q in smoke:
		q[1] -= dt; q[2] -= dt; if q[2] < 0.: q[2] = .16; var c := Vector2.from_angle(q[0].a); g.life.smoke(q[0].p + c * q[0].hl * .72, (q[0].z if q[0].get("z") != null else g.z) + .85, .9)
	smoke = smoke.filter(func(q): return q[1] > 0. and q[0] != null)
	shake = maxf(0., shake - dt * 1.9); mirror()
func foot(b: int, p: Vector2, z: float, k: float) -> int:
	if b >= BLOBS: return b
	blob.set_instance_transform(b, Transform3D(Basis.IDENTITY.scaled(Vector3(.46, 1, .46)), Vector3(p.x, z + .02, -p.y))); blob.set_instance_color(b, Color(0, 0, 0, .75 * k)); blob.set_instance_custom_data(b, Color(0, 0, 0, 0)); return b + 1
func put(i: int, p: Vector3, kind: float, size: float, k: float, c: Color, auto := 0.): glow.set_instance_transform(i, Transform3D(Basis.IDENTITY, p)); glow.set_instance_color(i, c); glow.set_instance_custom_data(i, Color(kind, size, k, auto))
func street(): # the nearest street lamps: halo, cone, and a pool of light on the ground
	lamps_at = g.pos; var p := Vector3(g.pos.x, g.z, -g.pos.y); var l := []; for q in g.campus.d.lamps: var e: float = p.distance_squared_to(q); if e < 62500.: l.append([e, q])
	l.sort_custom(func(a, b): return a[0] < b[0]); var n := 0; var warm := Color(1., .74, .4)
	for i in mini(LAMPS, l.size()):
		var q: Vector3 = l[i][1]; for k in 3:
			var at := q; var B := Basis.IDENTITY; if k == 2: at.y = g.campus.height(q.x, -q.z) + .22; B = Basis.IDENTITY.scaled(Vector3(8.5, 1, 8.5))
			fixed.set_instance_transform(n, Transform3D(B, at)); fixed.set_instance_color(n, warm); fixed.set_instance_custom_data(n, [Color(0, 1.5, 1.1, 1), Color(1, 7.5, .5, 1), Color(2, 1, .0 if i < 5 else .22, 1)][k]); n += 1
	fixed.visible_instance_count = n
func mirror(): # a small second picture from below the road, only while it is wet and the phone has room
	var on: bool = g.weather.wet > .25 and g.level > 3 and g.mode != 2 and not g.indoors and g.playing
	if not on: if view.render_target_update_mode != SubViewport.UPDATE_DISABLED: view.render_target_update_mode = SubViewport.UPDATE_DISABLED; lay.set_shader_parameter("mirrored", 0.)
	if not on: return
	if view.render_target_update_mode == SubViewport.UPDATE_DISABLED: view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; lay.set_shader_parameter("mirrored", 1.)
	var w := Vector2(DisplayServer.window_get_size()); var s := Vector2i((w * (300. / maxf(1., minf(w.x, w.y)))).round()).max(Vector2i(16, 16)); if view.size != s: view.size = s
	var c: Camera3D = g.cam; var h: float = g.drive.z if g.drive else g.campus.floor_at(g.pos.x, g.pos.y); var B := c.global_basis; var M := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	eye.fov = c.fov; eye.global_transform = Transform3D(Basis(M.call(B.x), -M.call(B.y), M.call(B.z)), Vector3(c.position.x, 2. * h - c.position.y, c.position.z))

# ---------- a crash
func burst(p: Vector2, z: float, dir: Vector2, hard: float, paint: Color): # hard: 0 to 1
	bits_o.visible = true; last_bit = g.clock; var n := int(10. + hard * 46.)
	for i in n:
		next = (next + 1) % BITS; var kind := i % 3; var v := Vector2.from_angle(dir.angle() + rng.randf_range(-1.5, 1.5)) * rng.randf_range(.6, 3. + hard * 5.); bits.set_instance_transform(next, Transform3D(Basis.IDENTITY, Vector3(p.x, z + .04, -p.y)))
		bits.set_instance_color(next, Color(1., .72, .3, 1.) if kind == 0 else Color(.62, .74, .76, .5) if kind == 1 else Color(paint, .5)); bits.set_instance_custom_data(next, Color(g.clock, v.x, rng.randf_range(.5, 2.5 + hard * 3.5), -v.y))
	for i in 3 + int(hard * 4.): g.life.puff(p + Vector2.from_angle(i * 1.7) * .5, z, .7 + hard * .9, .22)
	var far: float = p.distance_to(g.pos); if far < 70.: crash.volume_db = -20. + hard * 15. - far * .35; crash.pitch_scale = rng.randf_range(.86, 1.12); crash.play()
	if far < 12.: shake = maxf(shake, hard * (1. - far / 14.)); Input.vibrate_handheld(int(40 + hard * 160))
func jolt() -> Vector3: var k := shake * shake; return Vector3(sin(g.clock * 71.), sin(g.clock * 83. + 1.), sin(g.clock * 67. + 2.)) * .14 * k
func reset(): smoke.clear(); lamps_at = Vector2(1e9, 0)
