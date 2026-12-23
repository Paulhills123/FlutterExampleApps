extends Node3D
# UNN Campus Life. This file runs the game: loading, moving, driving, camera, time of day and picture quality.
const TIMES := [
	{n = "Morning", sun = Vector3(-.75, .62, .3), c = 0xffe6bf, e = .86, high = 0x4d8fd0, low = 0xcfdde0, up = Color(.36, .41, .48), down = Color(.25, .20, .15)},
	{n = "Noon", sun = Vector3(.35, 1, .35), c = 0xfff6e4, e = 1., high = 0x3f86d2, low = 0xc9dbe2, up = Color(.36, .42, .49), down = Color(.27, .22, .17)},
	{n = "Evening", sun = Vector3(.9, .27, -.2), c = 0xffa65c, e = .92, high = 0x5b7db4, low = 0xf0c597, up = Color(.34, .33, .39), down = Color(.25, .18, .13)},
	{n = "Night", sun = Vector3(-.4, .8, -.5), c = 0x9db6ff, e = .2, high = 0x0b1630, low = 0x1d2c48, up = Color(.075, .095, .155), down = Color(.045, .05, .07)}]
# picture quality, lowest first: lines drawn, shadow size and reach, how far the campus and full trees are drawn, grass reach
const LEVELS := [
	{h = 432, sh = 0, sr = 0., far = 330., tree = 40., near = 90., grass = 0., folk = 9, cars = 3},
	{h = 480, sh = 1024, sr = 26., far = 420., tree = 50., near = 110., grass = 0., folk = 14, cars = 4},
	{h = 540, sh = 1024, sr = 34., far = 560., tree = 65., near = 140., grass = 16., folk = 20, cars = 6},
	{h = 630, sh = 2048, sr = 46., far = 760., tree = 85., near = 180., grass = 22., folk = 28, cars = 8},
	{h = 720, sh = 2048, sr = 58., far = 1000., tree = 105., near = 220., grass = 28., folk = 38, cars = 10},
	{h = 1080, sh = 2048, sr = 70., far = 1100., tree = 130., near = 240., grass = 32., folk = 46, cars = 12}]
var campus: Campus
var man: Student
var moves: Moves
var people: Crowd
var traffic: Traffic
var life: Life
var clock := 0.; var squeeze := 1. # squeeze: below 1 on phones that struggle even at the lowest level
var world: Node3D
var hud: Hud
var sun: DirectionalLight3D
var env: Environment
var sky: ShaderMaterial
var hills: Node3D
var cam: Camera3D
var rides := {} # what each kind of vehicle is like
var parked: Array = [] # {type, p, z, a, pitch, hl, hw, high, gone, near, far, c}
var around: Array = []; var around_at := Vector2(1e9, 0)
var paints := {}
var playing := false
var pos := Vector2.ZERO; var z := 0.; var vz := 0.; var yaw := 0.; var pitch := .16; var face := 0.; var mode := 0; var high := 90.
var vel := Vector2.ZERO; var air := false; var turning := 0.; var looked := 9.; var drive = null; var time := 0; var tour := 0.; var cam_d := 4.3; var low := 0.
var tar_layer := {}; var tufts := {}; var tuft_mesh: Mesh; var tuft_mat: Material
var level := 3; var auto := true; var frames := 0; var spent := 0.; var good := 0; var hold := 0.; var lamp_at := Vector2(1e9, 0)
var cfg := ConfigFile.new(); var sound := {}

func _ready():
	hud = Hud.new(); hud.game = self; var layer := CanvasLayer.new(); layer.add_child(hud); add_child(layer)
	cfg.load("user://settings.cfg"); Engine.max_fps = 60
	# load in the background, so the phone never looks frozen
	var want := ["res://world.scn", "res://models/student.glb"]
	for p in want: ResourceLoader.load_threaded_request(p)
	while true:
		var t := 0.; var done := 0
		for p in want:
			var a := []
			if ResourceLoader.load_threaded_get_status(p, a) == ResourceLoader.THREAD_LOAD_LOADED: done += 1; t += 1.
			else: t += a[0]
		hud.loading(t / want.size() * .7); if done == want.size(): break
		await get_tree().process_frame
	campus = Campus.new(); hud.loading(.75); await get_tree().process_frame
	setup(); hud.loading(.85); await get_tree().process_frame
	await warm_up(); set_time(cfg.get_value("s", "time", 0)); hud.ready_to_play()

func setup():
	env = Environment.new(); var s := Sky.new(); sky = ShaderMaterial.new(); sky.shader = load("res://shaders/sky.gdshader"); sky.set_shader_parameter("clouds", load("res://art/clouds.png")); s.sky_material = sky; s.radiance_size = Sky.RADIANCE_SIZE_128; s.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = s; env.background_mode = Environment.BG_SKY; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.15; env.tonemap_white = 4.; env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_sky_affect = 0.; env.fog_depth_curve = 1.3
	var w := WorldEnvironment.new(); w.environment = env; add_child(w)
	sun = DirectionalLight3D.new(); sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.shadow_bias = .05; sun.shadow_normal_bias = 1.4; sun.shadow_opacity = .92; add_child(sun)
	cam = Camera3D.new(); cam.near = .2; cam.far = 1500.; add_child(cam)
	world = ResourceLoader.load_threaded_get("res://world.scn").instantiate(); add_child(world); hills = world.get_node("other/hills"); hills.scale = Vector3.ONE * 1.3
	world.get_node("other/wires").visibility_range_end = 260.
	var leaf: Material = load("res://art/leaf_near.tres"); var shapes := []
	for i in 7: shapes.append(load("res://models/tree_%d.res" % i))
	for q in campus.d.trees:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = shapes[q[0]]; mm.instance_count = q[2].size() / 16; mm.buffer = q[2]
		var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.position = q[1]; o.material_override = leaf; world.get_node("near").add_child(o)
	campus.d.erase("trees")
	man = Student.new(); add_child(man); moves = Moves.new(self)
	for r in campus.d.rides: r.open = r.get("open") == true; rides[r.type] = r; for part in ["near", "far", "body", "wheel"]: r[part + "_mesh"] = load("res://models/%s_%s.res" % [r.type, part])
	for q in campus.d.parked:
		var r: Dictionary = rides[q[0]]; var o := {type = q[0], p = Vector2(q[1], q[2]), z = q[3], a = q[4], pitch = 0., c = int(q[5]), hl = r.long / 2., hw = r.wide / 2., high = r.high, gone = false}
		for k in ["near", "far"]:
			var m := MeshInstance3D.new(); m.mesh = r[k + "_mesh"]; m.material_override = paint(o.type, o.c); o[k] = m; add_child(m)
			if k == "far": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		settle(o); parked.append(o)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in [0., 1.05, 2.1]:
		var c := Vector3(cos(a), 0, sin(a)) * .5
		for v in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]: st.set_normal(Vector3.UP); st.set_color(Color.WHITE); st.set_uv(Vector2(.012 + (v[0] * .5 + .5) * .476, .995 - v[1] * .24)); st.add_vertex(c * v[0] + Vector3(0, v[1] * .5 - .03, 0))
	tuft_mesh = st.commit(); tuft_mat = load("res://art/leaf_near.tres").duplicate(); tuft_mat.set_shader_parameter("sway", .12)
	for n in ["engine", "birds", "night", "step1", "step2", "bump", "cloth", "voices"]: var a := AudioStreamPlayer.new(); a.stream = load("res://sound/%s.wav" % n); add_child(a); sound[n] = a
	man.step_down.connect(func(): var a: AudioStreamPlayer = sound["step1" if randf() < .5 else "step2"]; a.volume_db = -20. + man.v * 1.4; a.pitch_scale = randf_range(.88, 1.1); a.play())
	people = Crowd.new(self); traffic = Traffic.new(self, people); life = Life.new(self); for n in [people, traffic, life]: add_child(n)
	var g: Array = campus.d.places[0]; pos = Vector2(g[1], g[2]); yaw = g[3]; face = yaw; z = campus.floor_at(pos.x, pos.y)
	auto = cfg.get_value("s", "auto", true); set_level(cfg.get_value("s", "level", first_level()))

func first_level() -> int: # a phone with little memory starts lower
	var m: int = OS.get_memory_info().get("physical", -1); return 3 if m <= 0 or m > 5e9 else 2 if m > 3.2e9 else 1

# draw one of everything behind the loading screen, so nothing stutters the first time it is seen
func warm_up():
	for q in [[0, 0], [2, 0], [5, 0], [11, 0]]:
		var p: Array = campus.d.places[mini(q[0], campus.d.places.size() - 1)]; pos = Vector2(p[1], p[2]); yaw = p[3]; z = campus.floor_at(pos.x, pos.y); aim(0., false); grass_now(); people.reset(); traffic.reset(); traffic.step(.01); people.step(.01); life.step(.2); life.puff(pos + Vector2(cos(yaw), sin(yaw)) * 5., z, .3); await get_tree().process_frame; hud.loading(.88 + q[0] * .01)
	var l := level
	for i in [0, 1, 4, l]: set_level(i); await get_tree().process_frame; await get_tree().process_frame
	for k in rides: var c := car(k, 0xffffff); add_child(c.g); c.g.position = Vector3(pos.x, z, -pos.y) + Vector3(cos(yaw), 0, -sin(yaw)) * 8.; await get_tree().process_frame; await get_tree().process_frame; c.g.queue_free()
	people.reset(); traffic.reset(); people.show_all(); var g: Array = campus.d.places[0]; pos = Vector2(g[1], g[2]); yaw = g[3]; face = yaw; z = campus.floor_at(pos.x, pos.y)
	var last = cfg.get_value("s", "place", 0)
	if last is Array and not campus.inside(last[0], last[1]): pos = Vector2(last[0], last[1]); yaw = last[2]; face = yaw; z = campus.floor_at(pos.x, pos.y)

func paint(type: String, c: int, own := false) -> ShaderMaterial:
	var k := "%s%d%s" % [type, c, own]; if paints.has(k): return paints[k]
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/car.gdshader"); m.set_shader_parameter("look", load("res://models/%s.jpg" % type)); m.set_shader_parameter("kind", load("res://models/%s_mat.jpg" % type)); m.set_shader_parameter("paint", Color.hex((c << 8) | 255))
	paints[k] = m; return m

func settle(o: Dictionary): # stand a parked vehicle in its place
	for k in ["near", "far"]: var m: MeshInstance3D = o[k]; m.basis = Basis(Vector3.UP, o.a) * Basis(Vector3.BACK, o.pitch); m.position = Vector3(o.p.x, o.z, -o.p.y); m.visible = not o.gone

func car(type: String, c: int) -> Dictionary: # one that can be driven, with wheels that turn
	var r: Dictionary = rides[type]; var g := Node3D.new(); var body := MeshInstance3D.new(); body.mesh = r.body_mesh; body.material_override = paint(type, c, true); g.add_child(body); var wheels := []
	for w in r.wheels:
		var hub := Node3D.new(); var spin := Node3D.new(); var m := MeshInstance3D.new(); m.mesh = r.wheel_mesh; m.material_override = body.material_override; hub.position = Vector3(w[0], w[1], w[2])
		if w[2] > 0.: m.rotation.y = PI
		spin.add_child(m); hub.add_child(spin); g.add_child(hub); wheels.append([hub, spin, w[0] > 0., w[1]])
	return {g = g, body = body, wheels = wheels}

# ---------- time of day
func set_time(i: int):
	time = i; var t: Dictionary = TIMES[i]; var d: Vector3 = t.sun.normalized(); sun.look_at_from_position(d, Vector3.ZERO, Vector3.UP if absf(d.y) < .95 else Vector3.RIGHT); sun.light_color = Color.hex((t.c << 8) | 255); sun.light_energy = t.e
	var low := Color.hex((t.low << 8) | 255); var night := i == 3; sky.set_shader_parameter("high", Color.hex((t.high << 8) | 255)); sky.set_shader_parameter("low", low); sky.set_shader_parameter("glow", sun.light_color * (.3 if night else 1.)); sky.set_shader_parameter("sun", d); sky.set_shader_parameter("earth", Color(.03, .03, .04) if night else Color(.36, .27, .19)); sky.set_shader_parameter("stars", 1. if night else 0.)
	env.fog_light_color = low; env.fog_light_energy = 1.; env.ambient_light_color = Color(.66, .68, .70) if not night else Color(.36, .40, .52); env.ambient_light_energy = .9
	for q in [["night", [0., 0., .35, 1.][i]], ["amb_up", Vector3(t.up.r, t.up.g, t.up.b)], ["amb_down", Vector3(t.down.r, t.down.g, t.down.b)]]: RenderingServer.global_shader_parameter_set(q[0], q[1])
	var h: ShaderMaterial = hills.material_override; h.set_shader_parameter("low", low); h.set_shader_parameter("high", low.lerp(Color(.05, .07, .12) if night else Color(.30, .42, .33), .62)); lamp_at = Vector2(1e9, 0)
	if playing: ambience()
	cfg.set_value("s", "time", i)
func ambience(): sound.birds.stop(); sound.night.stop(); var a: AudioStreamPlayer = sound.night if time == 3 else sound.birds; a.volume_db = -17.; a.play(); sound.voices.volume_db = -60.; sound.voices.play()

# ---------- picture quality
func set_level(i: int):
	level = clampi(i, 0, LEVELS.size() - 1); var l: Dictionary = LEVELS[level]; var v := get_viewport()
	v.scaling_3d_scale = clampf(l.h * squeeze / maxf(1., minf(DisplayServer.window_get_size().x, DisplayServer.window_get_size().y)), .4, 1.); v.msaa_3d = Viewport.MSAA_2X if level >= 4 else Viewport.MSAA_DISABLED
	sun.shadow_enabled = l.sh > 0; if l.sh: RenderingServer.directional_shadow_atlas_set_size(l.sh, true); sun.directional_shadow_max_distance = l.sr
	if people: people.want = roundi(l.folk * squeeze); traffic.want = roundi(l.cars * squeeze)
	apply_reach(); for k in tufts: tufts[k].queue_free()
	tufts.clear(); if tuft_mat: tuft_mat.set_shader_parameter("fade", maxf(l.grass, 1.))
func apply_reach(): # how far away each group is still drawn. From the air everything reaches further.
	var l: Dictionary = LEVELS[level]; var up := mode == 2 or not playing; var far: float = l.far * (1.5 if up else 1.)
	env.fog_depth_begin = far * (.45 if up else .18); env.fog_depth_end = far
	for q in [["main", 0., far + 180.], ["land", 0., far + 200.], ["lay", 0., far * .8 + 180.], ["fine", 0., l.near + 130.], ["props", 0., l.near + 130.], ["sign", 0., l.near + 60.], ["near", 0., l.tree], ["far", l.tree, far + 70.]]:
		for m in world.get_node(q[0]).get_children(): m.visibility_range_begin = q[1]; m.visibility_range_end = q[2]; 
	for o in parked: o.near.visibility_range_end = 20.; o.far.visibility_range_begin = 20.; o.far.visibility_range_end = l.near
func watch(dt: float): # auto quality: steps down quickly when the phone struggles, steps up slowly when it has room to spare
	frames += 1; spent += dt; hold -= dt; if spent < 1.5: return
	var fps := frames / spent; frames = 0; spent = 0.; hud.fps = fps; if not auto or not playing or hold > 0.: return
	if fps < 25. and level == 0 and squeeze > .7: squeeze -= .15; set_level(0); hold = 2.
	if fps < 27. and level > 0: set_level(level - (2 if fps < 18. and level > 1 else 1)); hold = 2.; good = -20
	elif fps < 42. and level > 1: set_level(level - 1); hold = 2.; good = -20
	elif fps > 57. and level < 4: good += 1; if good > 7: good = 0; hold = 3.; set_level(level + 1)
	else: good = mini(good, 0)

# ---------- each picture
func _process(dt: float):
	if not playing:
		if hud.stage == 1: orbit(dt); return
		return
	if hud.menu.visible: return
	dt = minf(dt, .06); watch(dt); clock += dt; RenderingServer.global_shader_parameter_set("clock", clock); var mv := step(dt); traffic.step(dt); people.step(dt); life.step(dt); murmur(dt); aim(dt, true); show_man(dt, mv); grass(); lamps(); hud.tick(dt)
	if drive:
		var a: AudioStreamPlayer = sound.engine; if not a.playing: a.play()
		a.pitch_scale = .7 + absf(drive.v) / rides[drive.o.type].top * 1.25 + (.12 if hud.gas else 0.); a.volume_db = -19. + (3. if hud.gas else 0.)
	elif sound.engine.playing: sound.engine.stop()
func murmur(dt: float): # talking, louder where more people stand close
	var n := 0.; for s in people.folk: if s.job in [1, 3] and s.far < 22.: n += (1. - s.far / 22.) * .4
	var a: AudioStreamPlayer = sound.voices; a.volume_db += (linear_to_db(clampf(n, .001, 1.)) - 21. - a.volume_db) * minf(1., dt * 2.)
func orbit(dt: float):
	tour += dt * .05; var c := Vector2(campus.d.sc[0], campus.d.sc[1]); var q := c + Vector2.from_angle(tour - 1.9) * 210.; var h := campus.height(c.x, c.y)
	cam.fov = 58.; cam.position = Vector3(q.x, h + 62., -q.y); cam.look_at(Vector3(c.x, h - 12., -c.y)); man.visible = false; hills.position = Vector3(cam.position.x, 0, cam.position.z)

func near_rides() -> Array:
	if around_at.distance_squared_to(pos) > 9.: around_at = pos; around = parked.filter(func(o): return o.p.distance_squared_to(pos) < 196.)
	if not traffic: return around
	var l := around.duplicate(); for r in traffic.rides: if r.dist < 16.: l.append(r)
	return l
func keep_in(): pos.x = clampf(pos.x, campus.gx0 + 30., campus.gx0 + 2824.); pos.y = clampf(pos.y, campus.gy0 - 2180., campus.gy0 - 30.)

func step(dt: float) -> float:
	var f := hud.stick.y; var s := hud.stick.x; looked += dt
	if drive and mode != 2: steer(dt); return 0.
	var c := cos(yaw); var n := sin(yaw); var dir := Vector2(c * f + n * s, n * f - c * s)
	if mode == 2:
		pos += dir * (110. if hud.run else 42.) * dt; high = clampf(high + (float(hud.jump) - float(hud.sink)) * 40. * dt, 6., 400.); keep_in(); return 0.
	var p := minf(1., dir.length())
	if p > .3 and moves.rest != "" and moves.act.is_empty(): moves.get_up()
	if moves.step(dt): moves.breathe(dt, false, 0.); turning = 0.; return 0.
	if moves.rest != "": moves.breathe(dt, false, 0.); return 0.
	var running: bool = hud.run and not moves.tired and not moves.duck
	var v := 0. if p < .08 else 6.2 if running else (.9 if p < .6 else 1.5) if moves.duck else 1.45 if p < .6 else 1.45 + (p - .6) / .4 * 1.95
	if v > 0.: v *= clampf(1. - (campus.height(pos.x + dir.x, pos.y + dir.y) - campus.height(pos.x, pos.y)) * .8, .6, 1.08) # slower uphill
	vel = vel.lerp(Vector2.ZERO if p < .08 else dir / p * v, minf(1., dt * (1.5 if air else 7. if v > 0. else 10.))); var sp := vel.length(); if sp < .04 and v == 0.: sp = 0.; vel = Vector2.ZERO
	moves.breathe(dt, running, sp); var from := pos; var box := near_rides()
	if sp > 0. or box.size() > around.size():
		var k := maxi(1, ceili(sp * dt / .2))
		for i in k:
			var old := pos; pos += vel * dt / k; if campus.floor_at(pos.x, pos.y) > z + .95: pos = old
			pos = campus.push(pos, .42, box)
	pos = people.shove(pos); keep_in(); var g := campus.floor_at(pos.x, pos.y)
	if hud.jump and not air: hud.jump = false; moves.jump()
	if air:
		z += vz * dt; vz -= 12. * dt; if z <= g: z = g; air = false; man.step_down.emit(); life.puff(pos, z - .1, .7, .3); moves.landed(-vz); vz = 0.
	elif z - g > 1.: air = true
	else: z += (g - z) * minf(1., dt * 14.)
	turning = 0.
	if sp > .1: var q := wrapf(vel.angle() - face, -PI, PI) * minf(1., dt * 9.); face += q; turning = q / dt
	return minf(sp, pos.distance_to(from) / dt + .3) # legs slow down against a wall

# ---------- driving
func reach():
	near_rides(); if drive or mode == 2: return null
	var best = null; var bd := 1.7
	for o in around:
		var e: Vector2 = (pos - o.p).rotated(-o.a).abs() - Vector2(o.hl, o.hw); var d := e.max(Vector2.ZERO).length(); if d < bd: bd = d; best = o
	return best
func board(o: Dictionary):
	moves.clear(); o.gone = true; settle(o); var c := car(o.type, o.c); add_child(c.g); drive = {o = o, car = c, v = 0., a = o.a, st = 0., z = o.z, pit = 0., rol = 0., hit = 0.}; pos = o.p; yaw = o.a; pitch = .2; looked = 9.; vel = Vector2.ZERO; air = false; cam_d = 5.; place_car(0., 0.)
func leave():
	var o: Dictionary = drive.o; o.p = pos; o.z = drive.z; o.a = drive.a; o.pitch = drive.pit; o.gone = false; settle(o); drive.car.g.queue_free(); drive = null; around_at = Vector2(1e9, 0); var box := near_rides()
	for q in [Vector2(.2, o.hw + .6), Vector2(.2, -o.hw - .6), Vector2(-o.hl - .8, 0), Vector2(o.hl + .8, 0)]:
		var p: Vector2 = o.p + q.rotated(o.a); if not campus.inside(p.x, p.y) and campus.push(p, .42, box).distance_to(p) < .25: pos = p; break
	z = campus.floor_at(pos.x, pos.y); face = o.a + PI / 2; pitch = .12
func use():
	if drive: leave(); return
	var o = reach(); if o: board(o); return
	var b := moves.near_bench(); if b >= 0 and moves.idle() and not air: moves.sit_bench(b)
	elif moves.rest != "": moves.get_up()

func steer(dt: float):
	var d: Dictionary = drive; var k: Dictionary = rides[d.o.type]; var f := float(hud.gas) - float(hud.brake); var v: float = d.v; var top: float = k.top * (1. if campus.kind(pos.x, pos.y) == 1 else .5); var a := 0.
	if f > 0.: a = 11. if v < -.3 else k.pull * maxf(0., 1. - v / top)
	elif f < 0.: a = -11. if v > .3 else -2.6 * maxf(0., 1. + v / 5.)
	a -= signf(v) * minf(absf(v) / dt, (.9 if f == 0. else 0.) + (4. if absf(v) > top else 0.)); v += a * dt
	d.st += (-hud.stick.x * .6 / (1. + absf(v) * .085) - d.st) * minf(1., dt * 7.); var box := near_rides(); var n := maxi(1, ceili(absf(v) * dt / .3)); var R: float = k.wide / 2. + .04; var E: float = k.long / 2. - R
	for i in n:
		if v == 0.: break
		var go := v * dt / n; var was := pos; var was_a: float = d.a; d.a += go / k.base * tan(d.st); var c := Vector2.from_angle(d.a); pos += c * go; var b := Vector2.ZERO
		for e in [E, 0., -E]:
			var h: Vector2 = pos + c * e + b; var m := campus.push(h, R, box) - h; if m != Vector2.ZERO: b += m; if e != 0.: d.a += c.cross(m) / e * .35
		if b.length() > 1e-2:
			pos += b; var hard := minf(1., absf(b.dot(c)) / absf(go)); if hard > .5 and absf(v) > 3. and d.hit <= 0.: sound.bump.volume_db = -14. + absf(v) * .5; sound.bump.play(); d.hit = .5; Input.vibrate_handheld(60)
			v *= 1. - .85 * hard
		var q: Vector2 = pos + Vector2.from_angle(d.a) * signf(go) * k.long * .45; if campus.floor_at(q.x, q.y) > d.z + .35 * k.long: pos = was; d.a = was_a; v = 0.
	d.v = v; d.hit -= dt; keep_in(); place_car(dt, a)
	if looked > 1.1 and absf(v) > .8: yaw += wrapf(d.a - yaw, -PI, PI) * minf(1., dt * (1.6 + absf(v) * .12)); if mode == 0: pitch += (.17 - pitch) * minf(1., dt * 1.5)
func place_car(dt: float, a: float):
	var d: Dictionary = drive; var k: Dictionary = rides[d.o.type]; var c := Vector2.from_angle(d.a); var side := c.orthogonal() * -1.; if side.dot(Vector2(-c.y, c.x)) < 0.: side = -side
	var l: float = k.base / 2.; var w: float = k.wide * .42; var h := []
	for q in [c * l + side * w, c * l - side * w, -c * l + side * w, -c * l - side * w]: h.append(campus.floor_at(pos.x + q.x, pos.y + q.y))
	var F: float = (h[0] + h[1]) / 2.; var B: float = (h[2] + h[3]) / 2.; var e := minf(1., dt * 12.) if dt > 0. else 1.
	d.z += ((F + B) / 2. - d.z) * e; d.pit += (atan2(F - B, k.base) - d.pit) * e; d.rol += (atan2((h[1] + h[3] - h[0] - h[2]) / 2., 2. * w) - d.rol) * e; z = d.z; face = d.a
	var g: Node3D = d.car.g; g.position = Vector3(pos.x, d.z, -pos.y); g.basis = Basis(Vector3.UP, d.a) * Basis(Vector3.BACK, d.pit) * Basis(Vector3.RIGHT, d.rol)
	d.car.body.basis = Basis(Vector3.RIGHT, clampf(d.v * d.v * tan(d.st) / k.base * .006, -.05, .05)) * Basis(Vector3.BACK, clampf(a * .004, -.03, .03))
	for q in d.car.wheels: q[1].rotation.z -= d.v * dt / q[3]; if q[2]: q[0].rotation.y = d.st
	d.car.body.material_override.set_shader_parameter("headlights", 1. if time >= 2 else 0.)

# ---------- camera
func blocked(p: Vector2, h: float) -> bool:
	if campus.inside(p.x, p.y) or campus.floor_at(p.x, p.y) > h - .2: return true
	for o in near_rides(): if not o.gone and h < o.z + o.high: var e: Vector2 = (p - o.p).rotated(-o.a).abs(); if e.x < o.hl + .25 and e.y < o.hw + .25: return true
	return false
func aim(dt: float, ease: bool):
	var c := Vector2.from_angle(yaw); var q := cos(pitch); var s := sin(pitch); var at: Vector3; var to: Vector3; man.visible = mode == 0 and (not drive or rides[drive.o.type].open); cam.fov = 58.
	if mode == 2: var h := campus.height(pos.x, pos.y) + high; at = Vector3(pos.x, h, -pos.y); to = at + Vector3(c.x * cos(pitch + .35), -sin(pitch + .35), -c.y * cos(pitch + .35))
	elif mode == 1:
		at = Vector3(pos.x, z + 1.64 + (0. if air else (man.hips() - .93) * (.7 if man.duck < .1 and moves.idle() else 1.)), -pos.y)
		if drive: var e: Array = rides[drive.o.type].eye; var p := pos + Vector2(e[0], e[1]).rotated(drive.a); at = Vector3(p.x, drive.z + e[2] + sin(drive.pit) * e[0], -p.y)
		to = at + Vector3(c.x * q, -s, -c.y * q)
	else:
		low += ((.45 if moves.duck else .5 if moves.rest in ["bench", "ground"] else 0.) - low) * minf(1., dt * 5.); var top: float = z + 1.55 - low; var d := 4.3 if moves.rest != "dance" else 5.; var side := Vector2(c.y, -c.x) * .45; var ahead := 3.
		if drive: var k: Dictionary = rides[drive.o.type]; top = drive.z + k.high + .1; d = k.long + 3.4; side = Vector2.ZERO; ahead = 4.; cam.fov = 58. + minf(9., absf(drive.v) * .45)
		var t := .6 if not drive else 2.; var full := d
		while t <= full:
			if blocked(pos - c * q * t + side, top + s * t): d = maxf(.9 if not drive else 2.6, t - .4); break
			t += .35
		# move in at once when something is in the way, drift back out gently
		cam_d = d if d < cam_d or not ease else cam_d + (d - cam_d) * minf(1., dt * 3.); var p := pos - c * q * cam_d + side; at = Vector3(p.x, top + s * cam_d, -p.y); if cam_d < 1.3 and not drive: man.visible = false
		to = Vector3(pos.x + c.x * ahead, top - (.25 if drive else 0.) - s * 2.35, -pos.y - c.y * ahead)
	cam.position = at; cam.look_at(to); hills.position = Vector3(at.x, 0, at.z); RenderingServer.global_shader_parameter_set("walker", Vector3(pos.x, z, -pos.y))
func show_man(dt: float, mv: float):
	if drive:
		if mode == 0 and rides[drive.o.type].open: var e: Array = rides[drive.o.type].seat; var p := pos + Vector2(e[0], e[1]).rotated(drive.a); man.sit(); man.basis = Basis(Vector3.UP, drive.a); man.position = Vector3(p.x, drive.z + e[2] - man.hips() + .07, -p.y)
		return
	if mode == 2: return
	man.position = Vector3(pos.x, z, -pos.y); man.rotation = Vector3(0, face, 0); man.look = clampf(wrapf(yaw - face, -PI, PI), -1.1, 1.1) * float(mv < 4.); man.animate(dt, mv, air, turning, moves.duck)
func set_mode(m: int):
	if drive and mode == 2: pos = Vector2(drive.car.g.position.x, -drive.car.g.position.z)
	mode = m; if m == 2: high = 70.; pitch = .2
	else:
		pitch = .12; if not drive: free_spot()
	apply_reach()
func free_spot(): # never land inside a building
	var r := 0.
	while r < 60.:
		for a in 12: var p := pos + Vector2.from_angle(a * PI / 6.) * r; if not campus.inside(p.x, p.y): around_at = Vector2(1e9, 0); pos = p; pos = campus.push(p, .5, near_rides()); z = campus.floor_at(pos.x, pos.y); air = false; vz = 0.; return
		r += 1.5
func go(x: float, y: float, turn = null):
	if drive: if mode == 2: set_mode(0)
	if drive: leave()
	moves.clear(); people.reset(); traffic.reset(); vel = Vector2.ZERO; pos = Vector2(x, y); if turn != null: yaw = turn; face = yaw
	free_spot(); cam_d = 4.3; around_at = Vector2(1e9, 0)

# ---------- grass near the player, built one small square at a time so it never causes a pause
func grass():
	var reach_m: float = LEVELS[level].grass; if reach_m < 1. or mode == 2: return
	var q := 8.; var ci := floori(pos.x / q); var cj := floori(pos.y / q); var n := ceili(reach_m / q)
	for r in n + 1:
		for i in range(ci - r, ci + r + 1):
			for j in range(cj - r, cj + r + 1):
				if maxi(absi(i - ci), absi(j - cj)) != r: continue
				var k := Vector2i(i, j); if tufts.has(k): continue
				tufts[k] = tuft(i * q, j * q, q); return
	if tufts.size() > (2 * n + 3) * (2 * n + 3): for k in tufts.keys(): if maxi(absi(k.x - ci), absi(k.y - cj)) > n + 1: tufts[k].queue_free(); tufts.erase(k)
func grass_now(): for i in 200: grass()
func tuft(x: float, y: float, q: float) -> Node3D:
	var l := []; var rng := RandomNumberGenerator.new(); rng.seed = hash(Vector2(x, y))
	for i in 34:
		var a := x + rng.randf() * q; var b := y + rng.randf() * q; var t := rng.randf(); var h := rng.randf()
		if campus.kind(a, b) != 3 or campus.kind(a + .5, b) == 1 or campus.kind(a - .5, b) == 1: continue
		l.append([Transform3D(Basis(Vector3.UP, t * 6.28).scaled(Vector3(1., .5 + h * .7, 1.) * (.55 + t * .5)), Vector3(a, campus.height(a, b), -b)), Color(.62 + h * .22, .64 + h * .14, .42 + t * .1)])
	var o := MultiMeshInstance3D.new(); if l.is_empty(): add_child(o); return o
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.mesh = tuft_mesh; m.instance_count = l.size(); for i in l.size(): m.set_instance_transform(i, l[i][0]); m.set_instance_color(i, l[i][1])
	o.multimesh = m; o.material_override = tuft_mat; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); return o

func lamps():
	if time < 2: return
	if lamp_at.distance_squared_to(pos) > 25.:
		lamp_at = pos; var p := Vector3(pos.x, z, -pos.y); var l := []
		for q in campus.d.lamps: var e: float = p.distance_squared_to(q); if e < 22500.: l.append([e, q])
		l.sort_custom(func(a, b): return a[0] < b[0]); for i in 5: RenderingServer.global_shader_parameter_set("lamp%d" % i, l[i][1] if i < l.size() else Vector3(0, -999, 0))
	RenderingServer.global_shader_parameter_set("lamp5", Vector3(pos.x + cos(drive.a) * 8., drive.z + 3., -pos.y - sin(drive.a) * 8.) if drive else Vector3(0, -999, 0))

func save():
	if campus and playing: cfg.set_value("s", "place", [pos.x, pos.y, yaw])
	cfg.set_value("s", "level", level); cfg.set_value("s", "auto", auto); cfg.save("user://settings.cfg")
func _notification(w: int):
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_WM_CLOSE_REQUEST: save(); if hud: hud.let_go()
	if w == NOTIFICATION_WM_GO_BACK_REQUEST: hud.back()
