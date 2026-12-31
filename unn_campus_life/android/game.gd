extends Node3D
# UNN Campus Life. This file runs the game: loading, moving, driving, camera, time of day and picture quality.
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
var life: Life; var beasts: Animals
var weather: Weather; var dim := false; var clear := 1.; var heard := -1 # dim: vehicles use their lights. clear: how far one sees through rain or dust
var clock := 0.; var blockade := 0.; var squeeze := 1. # squeeze: below 1 on phones that struggle even at the lowest level
var world: Node3D
var hud: Hud
var net: Net # playing together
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

var study: Study; var ballgame: Football; var fx: Fx; var crash: Crash; var doors: Doors; var passing := false; var vel_was := Vector2.ZERO; var lean := Vector2.ZERO; var walls_mat: ShaderMaterial; var out_benches := []; var indoors = null # indoors: the rooms of the building one is in, see rooms.gd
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
	campus = Campus.new(); walls_mat = load("res://art/world.tres"); load("res://shaders/world_open.gdshader"); load("res://shaders/room.gdshader"); hud.loading(.75); await get_tree().process_frame
	setup(); hud.loading(.85); await get_tree().process_frame
	await warm_up(); weather.begin(); hud.ready_to_play()

func setup():
	env = Environment.new(); var s := Sky.new(); sky = ShaderMaterial.new(); sky.shader = load("res://shaders/sky.gdshader"); sky.set_shader_parameter("clouds", load("res://art/clouds.png")); s.sky_material = sky; s.radiance_size = Sky.RADIANCE_SIZE_128; s.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = s; env.background_mode = Environment.BG_SKY; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_exposure = .93; env.tonemap_white = 5.; env.fog_enabled = true; env.fog_light_energy = 1.; env.ambient_light_energy = .9; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_sky_affect = 0.; env.fog_depth_curve = 1.3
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
	for r in campus.d.rides: r.open = r.get("open") == true; rides[r.type] = r; for part in ["near", "far", "body", "wheel", "shell", "door"]: var file := "res://models/%s_%s.res" % [r.type, part]; r[part + "_mesh"] = load(file) if ResourceLoader.exists(file) else null
	Bike.add(self)
	for q in campus.d.parked:
		var r: Dictionary = rides[q[0]]; var o := {type = q[0], p = Vector2(q[1], q[2]), z = q[3], a = q[4], pitch = 0., c = int(q[5]), hl = r.long / 2., hw = r.wide / 2., high = r.high, gone = false, loose = null, dents = [], hurt = 0., mat = null}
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
	net = Net.new(self); add_child(net); people = Crowd.new(self); traffic = Traffic.new(self, people); life = Life.new(self); weather = Weather.new(self); fx = Fx.new(self); crash = Crash.new(self); doors = Doors.new(self); beasts = Animals.new(self); for n in [people, traffic, life, weather, beasts, fx]: add_child(n)
	study = Study.new(self); add_child(study); study.desk = hud.desk; ballgame = Football.new(self); add_child(ballgame); hud.desk.s = study
	var g: Array = campus.d.places[0]; pos = Vector2(g[1], g[2]); yaw = g[3]; face = yaw; z = campus.floor_at(pos.x, pos.y)
	auto = cfg.get_value("s", "auto", true); set_level(cfg.get_value("s", "level", first_level()))

func first_level() -> int: # a phone with little memory starts lower
	var m: int = OS.get_memory_info().get("physical", -1); return 3 if m <= 0 or m > 5e9 else 2 if m > 3.2e9 else 1

# draw one of everything behind the loading screen, so nothing stutters the first time it is seen
func warm_up():
	for q in [[0, 0], [2, 0], [5, 0], [11, 0]]:
		var p: Array = campus.d.places[mini(q[0], campus.d.places.size() - 1)]; pos = Vector2(p[1], p[2]); yaw = p[3]; z = campus.floor_at(pos.x, pos.y); aim(0., false); grass_now(); people.reset(); traffic.reset(); traffic.step(.01); people.step(.01); life.step(.2); weather.drops.visible = true; life.puff(pos + Vector2(cos(yaw), sin(yaw)) * 5., z, .3); await get_tree().process_frame; hud.loading(.88 + q[0] * .01)
	var l := level
	for i in [0, 1, 4, l]: set_level(i); await get_tree().process_frame; await get_tree().process_frame
	for k in rides: var c := car(k, 0xffffff); add_child(c.g); c.g.position = Vector3(pos.x, z, -pos.y) + Vector3(cos(yaw), 0, -sin(yaw)) * 8.; await get_tree().process_frame; await get_tree().process_frame; c.g.queue_free()
	fx.burst(pos + Vector2.from_angle(yaw) * 5., z, Vector2.RIGHT, .5, Color.WHITE); await get_tree().process_frame; fx.reset(); fx.crash.stop()
	for b in campus.d.buildings: if b.n == "Nkrumah": enter([b, Rooms.doors_of(b)[1]], true); for i in 3: aim(0., false); await get_tree().process_frame # the inside of a building
	go_out(true); people.reset(); traffic.reset(); beasts.reset(); people.show_all(); var g: Array = campus.d.places[0]; pos = Vector2(g[1], g[2]); yaw = g[3]; face = yaw; z = campus.floor_at(pos.x, pos.y)
	var last = cfg.get_value("s", "place", 0)
	if last is Array and not campus.inside(last[0], last[1]): pos = Vector2(last[0], last[1]); yaw = last[2]; face = yaw; z = campus.floor_at(pos.x, pos.y)

func paint(type: String, c: int, own := false) -> ShaderMaterial:
	var k := "%s%d%s" % [type, c, own]; if paints.has(k): return paints[k]
	var two := Bike.pictures() if type == "bike" else [load("res://models/%s.jpg" % type), load("res://models/%s_mat.jpg" % type)]
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/car.gdshader"); m.set_shader_parameter("look", two[0]); m.set_shader_parameter("kind", two[1]); m.set_shader_parameter("paint", Color.hex((c << 8) | 255))
	paints[k] = m; return m

func settle(o: Dictionary): # stand a parked vehicle in its place
	for k in ["near", "far"]: var m: MeshInstance3D = o[k]; m.basis = Basis(Vector3.UP, o.a) * Basis(Vector3.BACK, o.pitch) * Basis(Vector3.RIGHT, o.get("tip", 0.) + (.13 if o.type == "bike" else 0.)); m.position = Vector3(o.p.x, o.z, -o.p.y); m.visible = not o.gone

func car(type: String, c: int) -> Dictionary: # one that can be driven, with wheels that turn
	var r: Dictionary = rides[type]; var g := Node3D.new(); var body := MeshInstance3D.new(); body.mesh = r.shell_mesh if r.shell_mesh else r.body_mesh; body.material_override = paint(type, c, true); g.add_child(body); var wheels := []; var door = null
	if r.door_mesh: var m := MeshInstance3D.new(); m.mesh = r.door_mesh; m.material_override = body.material_override; door = Node3D.new(); door.position = Vector3({sedan = .95, suv = .9, bus = 1.24}[type], {sedan = .3, suv = .38, bus = .36}[type], -.8); door.add_child(m); body.add_child(door)
	for w in r.wheels:
		var hub := Node3D.new(); var spin := Node3D.new(); var m := MeshInstance3D.new(); m.mesh = r.wheel_mesh; m.material_override = body.material_override; hub.position = Vector3(w[0], w[1], w[2])
		if w[2] > 0.: m.rotation.y = PI
		spin.add_child(m); hub.add_child(spin); g.add_child(hub); wheels.append([hub, spin, w[0] > 0., w[1]])
	var turns = null # what the legs turn
	if r.has("fork_mesh"): var f := MeshInstance3D.new(); f.mesh = r.fork_mesh; f.material_override = body.material_override; wheels[0][0].add_child(f); turns = MeshInstance3D.new(); turns.mesh = r.crank_mesh; turns.material_override = body.material_override; turns.position = Bike.HUB; g.add_child(turns)
	return {g = g, body = body, wheels = wheels, door = door, crank = turns}

# ---------- time of day
func set_time(i: int): weather.choose_hour(Weather.HOURS[i]) # Morning, Noon, Evening, Night. The light itself is made in weather.gd
func ambience(): sound.birds.stop(); sound.night.stop(); heard = time; var a: AudioStreamPlayer = sound.night if time == 3 else sound.birds; a.volume_db = -17.; a.play(); sound.voices.volume_db = -60.; sound.voices.play()

# ---------- picture quality
func set_level(i: int):
	level = clampi(i, 0, LEVELS.size() - 1); var l: Dictionary = LEVELS[level]; var v := get_viewport()
	v.scaling_3d_scale = clampf(l.h * squeeze / maxf(1., minf(DisplayServer.window_get_size().x, DisplayServer.window_get_size().y)), .4, 1.); v.msaa_3d = Viewport.MSAA_2X if level >= 4 else Viewport.MSAA_DISABLED
	sun.shadow_enabled = l.sh > 0; if l.sh: RenderingServer.directional_shadow_atlas_set_size(l.sh, true); sun.directional_shadow_max_distance = l.sr
	if people: people.want = roundi(l.folk * squeeze); traffic.want = roundi(l.cars * squeeze)
	if fx: fx.set_level(level)
	apply_reach(); for k in tufts: tufts[k].queue_free()
	tufts.clear(); if tuft_mat: tuft_mat.set_shader_parameter("fade", maxf(l.grass, 1.))
func fog(): var l: Dictionary = LEVELS[level]; var up := mode == 2 or not playing; var far: float = l.far * (1.5 if up else 1.) * clear; env.fog_depth_begin = far * (.45 if up else .18) * clear; env.fog_depth_end = far
func apply_reach(): # how far away each group is still drawn. From the air everything reaches further.
	var l: Dictionary = LEVELS[level]; var up := mode == 2 or not playing; var far: float = l.far * (1.5 if up else 1.)
	fog()
	if indoors: room_light()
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
	if hud.busy(): return
	dt = minf(dt, .06); watch(dt); clock += dt; RenderingServer.global_shader_parameter_set("clock", clock); var mv := step(dt); traffic.step(dt); crash.step(dt); net.step(dt); study.step(dt); ballgame.step(dt); people.step(dt); life.step(dt); beasts.step(dt); murmur(dt); aim(dt, true); show_man(dt, mv); if ballgame.swing < .45: man.kick(ballgame.swing / .45)
	grass(); lamps(); fx.step(dt); hud.tick(dt)
	if drive and drive.o.type != "bike":
		var a: AudioStreamPlayer = sound.engine; if not a.playing: a.play()
		a.pitch_scale = .7 + absf(drive.v) / rides[drive.o.type].top * 1.25 + (.12 if hud.gas else 0.); a.volume_db = -19. + (3. if hud.gas else 0.)
	elif sound.engine.playing: sound.engine.stop()
func murmur(dt: float): # talking, louder where more people stand close
	if (time == 3) != (heard == 3): ambience()
	var w: AudioStreamPlayer = sound.night if time == 3 else sound.birds; w.volume_db = -17. - 16. * minf(1., weather.rain * 2.)
	var n := 0.; for s in people.folk: if s.job in [1, 3] and s.far < 22.: n += (1. - s.far / 22.) * .4
	var a: AudioStreamPlayer = sound.voices; a.volume_db += (linear_to_db(clampf(n, .001, 1.)) - 21. - a.volume_db) * minf(1., dt * 2.)
func orbit(dt: float):
	tour += dt * .05; var c := Vector2(campus.d.sc[0], campus.d.sc[1]); var q := c + Vector2.from_angle(tour - 1.9) * 210.; var h := campus.height(c.x, c.y)
	cam.fov = 58.; cam.position = Vector3(q.x, h + 62., -q.y); cam.look_at(Vector3(c.x, h - 12., -c.y)); man.visible = false; hills.position = Vector3(cam.position.x, 0, cam.position.z)

func near_rides() -> Array:
	if indoors: return []
	if around_at.distance_squared_to(pos) > 9.: around_at = pos; around = parked.filter(func(o): return o.p.distance_squared_to(pos) < 196.)
	if not traffic: return around
	var l := around.duplicate(); for r in traffic.rides: if r.dist < 16.: l.append(r)
	for f in net.cars(): if f.dist < 16.: l.append(f)
	return l
func keep_in(): pos.x = clampf(pos.x, campus.gx0 + 30., campus.gx0 + 2824.); pos.y = clampf(pos.y, campus.gy0 - 2180., campus.gy0 - 30.)

func step(dt: float) -> float:
	var f := hud.stick.y; var s := hud.stick.x; looked += dt; if ballgame.still(): f = 0.; s = 0.
	if passing: return 0.
	if not drive and mode != 2 and not indoors and doors.on.is_empty(): moves.struck()
	if indoors: indoors.step(dt)
	if doors.step(dt): return 0.
	if drive and mode != 2: steer(dt); return 0.
	var c := cos(yaw); var n := sin(yaw); var dir := Vector2(c * f + n * s, n * f - c * s)
	if mode == 2:
		pos += dir * (110. if hud.run else 42.) * dt; high = clampf(high + (float(hud.jump) - float(hud.sink)) * 40. * dt, 6., 400.); keep_in(); return 0.
	var p := minf(1., dir.length())
	if p > .3 and moves.rest != "" and moves.act.is_empty(): moves.get_up()
	if moves.step(dt): moves.breathe(dt, false, 0.); turning = 0.; return 0.
	if moves.rest != "": moves.breathe(dt, false, 0.); return 0.
	var running: bool = hud.run and not moves.tired and not moves.duck
	var v := 0. if p < .08 else 6.2 if running else (.6 + p * .9) if moves.duck else lerpf(.7, 1.75, p / .6) if p < .6 else lerpf(1.75, 3.7, (p - .6) / .4)
	if v > 0.: v *= clampf(1. - (campus.height(pos.x + dir.x, pos.y + dir.y) - campus.height(pos.x, pos.y)) * .8, .6, 1.08) # slower uphill
	vel = vel.lerp(Vector2.ZERO if p < .08 else dir / p * v, minf(1., dt * (2.2 if air else 9. if v > 0. else 12.))); var sp := vel.length(); if sp < .04 and v == 0.: sp = 0.; vel = Vector2.ZERO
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
	if sp > .1: var q := wrapf(vel.angle() - face, -PI, PI) * minf(1., dt * (11. if sp < 4. else 9.)); face += q; turning = q / dt
	if running and sp > 4. and not air and pos.distance_to(from) < sp * dt * .45 and moves.act.is_empty():
		blockade += dt
		if blockade > .08: blockade = -.5; moves.over()
	else: blockade = minf(blockade + dt, 0.) if blockade < 0. else 0.
	return minf(sp, pos.distance_to(from) / dt + .3) # legs slow down against a wall

# ---------- driving
func reach():
	near_rides(); if drive or mode == 2 or indoors or not doors.on.is_empty(): return null
	var best = null; var bd := 1.7
	for o in around:
		if o.gone: continue # a friend drives it
		var e: Vector2 = (pos - o.p).rotated(-o.a).abs() - Vector2(o.hl, o.hw); var d := e.max(Vector2.ZERO).length(); if d < bd: bd = d; best = o
	return best
func board(o: Dictionary, quick := false): # quick: without walking to the door
	moves.clear(); if not quick: doors.get_in(o); return
	o.gone = true; settle(o); var c := car(o.type, o.c); add_child(c.g); if o.mat: Crash.dress(c, o.mat)
	start_drive(o, c)
func start_drive(o: Dictionary, c: Dictionary):
	drive = {o = o, car = c, slip = Vector2.ZERO, w = 0., stop = false, v = 0., a = o.a, st = 0., z = o.z, pit = 0., rol = 0., hit = 0., sway = [0., 0., 0., 0., 0., 0.], pedal = 0., hung = 0.}; pos = o.p; yaw = o.a; pitch = .2; looked = 9.; vel = Vector2.ZERO; air = false; moves.clear(); Doors.swing(c, 0.); place_car(0., 0.)
func leave(quick := true):
	if not quick:
		if absf(drive.v) > .8 or drive.slip.length() > .8: drive.stop = true; return # brakes first
		place_car(0., 0.); if doors.room_by({type = drive.o.type, p = pos, a = drive.a, hw = drive.o.hw, hl = drive.o.hl, z = drive.z}): doors.get_out(); return
	var o: Dictionary = drive.o; o.p = pos; o.z = drive.z; o.a = drive.a; o.pitch = drive.pit; o.gone = false; settle(o); crash.show(o); drive.car.g.queue_free(); drive = null; around_at = Vector2(1e9, 0); var box := near_rides()
	for q in [Vector2(.2, o.hw + .6), Vector2(.2, -o.hw - .6), Vector2(-o.hl - .8, 0), Vector2(o.hl + .8, 0)]:
		var p: Vector2 = o.p + q.rotated(o.a); if not campus.inside(p.x, p.y) and campus.push(p, .42, box).distance_to(p) < .25: pos = p; break
	z = campus.floor_at(pos.x, pos.y); face = o.a + PI / 2; pitch = .12
# ---------- through a door into a building
func house(): # the door one stands at: [building, door] or null
	if drive or indoors or mode == 2: return null
	var best = null; var bd := 2.3
	for q in campus.buildings_near(pos): if absf(q.x - pos.x) < 90. and absf(q.y - pos.y) < 90.: for e in Rooms.doors_of(q): var l: float = pos.distance_to(e[0] + Vector2(e[1].y, -e[1].x) * .5); if l < bd: bd = l; best = [q, e]
	return best
func enter(h: Array, quick := false):
	var r := Rooms.new(self, h[0], h[1]); if not r.get_meta("fits"): r.free(); hud.say_now("This door is locked"); return
	moves.clear(); hud.let_go(); vel = Vector2.ZERO; var o: Vector2 = Vector2(h[1][1].y, -h[1][1].x)
	if not quick: # the door swings, one steps through, the picture dims for a moment
		passing = true; var leaf := Node3D.new(); var m := MeshInstance3D.new(); var x := BoxMesh.new(); x.size = Vector3(1., 2.08, .05); m.mesh = x; var s := StandardMaterial3D.new(); s.albedo_color = Color(.42, .27, .16); s.roughness = .5; m.material_override = s; m.position = Vector3(.5, 1.04, 0); leaf.add_child(m); var dark := MeshInstance3D.new(); var y := BoxMesh.new(); y.size = Vector3(1., 2.06, .02); dark.mesh = y; var t := StandardMaterial3D.new(); t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; t.albedo_color = Color(.02, .02, .025); dark.material_override = t; add_child(leaf); add_child(dark)
		var p: Vector2 = h[1][0] + o * .27 - h[1][1] * .5; leaf.position = Vector3(p.x, h[0].z0 + .47, -p.y); leaf.rotation.y = h[1][1].angle(); p = h[1][0] + o * .23; dark.position = Vector3(p.x, h[0].z0 + .47 + 1.04, -p.y); dark.rotation.y = h[1][1].angle(); doors.sound(1.1); var c := 0.; var a := pos; var b: Vector2 = h[1][0] + o * .75; var z1: float = z
		while c < 1.: c = minf(1., c + get_process_delta_time() / .75); await get_tree().process_frame; leaf.rotation.y = h[1][1].angle() + 1.5 * smoothstep(.1, .8, c); pos = a.lerp(b, smoothstep(.3, 1., c)); z = lerpf(z1, h[0].z0 + .47, smoothstep(0., .5, c)); face = lerp_angle(face, (-o).angle(), .2); man.animate(get_process_delta_time(), 1.3, false, 0.); man.reach(sin(minf(1., c * 1.6) * PI)); hud.dark = smoothstep(.7, 1., c)
		leaf.queue_free(); dark.queue_free(); passing = false
	cam.far = 130.; life.visible = false; beasts.visible = false; indoors = r; campus.room = r; add_child(r); out_benches = campus.d.benches; people.folk.clear(); r.show_floor(0); r.ensure(1); moves.bench = -1; pos = r.to(r.entry, 1.3); z = r.z0; face = r.iw.angle(); yaw = face; pitch = .12; cam_d = 1.6; air = false; vel = Vector2.ZERO; around_at = Vector2(1e9, 0)
	walls_mat.shader = load("res://shaders/world_open.gdshader"); walls_mat.set_shader_parameter("room_at", Vector2(r.at.x, -r.at.y)); walls_mat.set_shader_parameter("room_x", Vector2(r.ux.x, -r.ux.y)); walls_mat.set_shader_parameter("room", Vector4(r.u0 - .7, r.u1 + .7, -r.deep - .7, .4)); walls_mat.set_shader_parameter("room_h", Vector2(r.z0 - .6, r.z0 + r.lv * r.FH - .02)); room_light(); hud.clock = 9.; RenderingServer.global_shader_parameter_set("inner_at", Vector4(r.at.x, -r.at.y, r.ux.x, -r.ux.y)); RenderingServer.global_shader_parameter_set("inner_box", Vector4(r.u0 - .1, r.u1 + .1, -r.deep - .1, 0.))
func room_light(): Rooms.tell("fine", 1. if level > 1 else 0.); Rooms.tell("sunny", 1. if sun.shadow_enabled else 0.); var on := clampf(1. - smoothstep(2., 14., weather.up) + weather.rain * .5 + .12, 0., 1.); Rooms.tell("lamps_on", on); env.ambient_light_energy = .9 + 1.7 * on
func go_out(quick := false):
	var r: Rooms = indoors; if not r: return
	if not quick: passing = true; doors.sound(1.); var c := 0.; while c < 1.: c = minf(1., c + get_process_delta_time() / .3); await get_tree().process_frame; hud.dark = c
	env.ambient_light_energy = .9; cam.far = 1500.; life.visible = true; beasts.visible = true; passing = false; indoors = null; RenderingServer.global_shader_parameter_set("inner_box", Vector4.ZERO); campus.room = null; campus.d.benches = out_benches; people.taken.clear(); walls_mat.shader = load("res://shaders/world.gdshader"); var o := -r.iw; var way: float = r.ways[0]; for x in r.ways: if absf(x - r.back(pos).x) < absf(way - r.back(pos).x): way = x
	if quick and not r.at_door(): way = r.entry
	pos = r.to(way, -1.5); r.queue_free(); moves.clear(); around_at = Vector2(1e9, 0)
	z = campus.floor_at(pos.x, pos.y); if campus.inside(pos.x, pos.y) or campus.push(pos, .42, near_rides()).distance_to(pos) > .5: free_spot()
	z = campus.floor_at(pos.x, pos.y); face = o.angle(); yaw = face; cam_d = 1.2; air = false; vel = Vector2.ZERO; people.reset(); hud.clock = 9.

func use():
	if not doors.on.is_empty() or passing: return
	if indoors and indoors.at_door() and moves.idle(): go_out(); return
	if drive: leave(false); return
	var o = reach(); if o: board(o); return
	var b := moves.near_bench(); if b >= 0 and moves.idle() and not air: moves.sit_bench(b); return
	var h = house(); if h and moves.idle() and not air: enter(h); return
	if moves.rest != "": moves.get_up()

func steer(dt: float):
	var d: Dictionary = drive; var k: Dictionary = rides[d.o.type]; var f := float(hud.gas) - float(hud.brake); var v: float = d.v; if d.stop: f = -signf(v) if absf(v) > .5 else 0.
	if d.stop and absf(v) <= .8 and d.slip.length() < .8: d.stop = false; d.v = 0.; leave(false); return
	var top: float = k.top * (1. if campus.kind(pos.x, pos.y) == 1 else .5 if d.o.type != "bike" else .75) * (.45 if d.o.hurt > 2.2 else .8 if d.o.hurt > .9 else 1.); var a := 0.
	if f > 0.: a = 11. if v < -.3 else k.pull * maxf(0., 1. - v / top)
	elif f < 0.: a = -11. if v > .3 else -2.6 * maxf(0., 1. + v / 5.)
	a -= signf(v) * minf(absf(v) / dt, (.9 if f == 0. else 0.) + (4. if absf(v) > top else 0.)); v += a * dt
	d.st += (-hud.stick.x * .6 / (1. + absf(v) * .085) - d.st) * minf(1., dt * 7.); var box := near_rides(); var n := maxi(1, ceili(absf(v) * dt / .3)); var R: float = k.wide / 2. + .04; var E: float = k.long / 2. - R
	for i in n:
		if v == 0.: break
		var go := v * dt / n; var was := pos; var was_a: float = d.a; d.a += go / k.base * tan(d.st); var c := Vector2.from_angle(d.a); pos += c * go; var b := Vector2.ZERO
		for e in [E, 0., -E]:
			var h: Vector2 = pos + c * e + b; var m := campus.push(h, R, []) - h; if m != Vector2.ZERO: b += m; if e != 0.: d.a += c.cross(m) / e * .35
		if b.length() > 1e-2:
			pos += b; var hard := minf(1., absf(b.dot(c)) / absf(go)); if hard > .25 and absf(v) > 2. and d.hit <= 0.: sound.bump.volume_db = -14. + absf(v) * .5; sound.bump.play(); crash.wall(d, absf(v) * hard, b); d.w += c.cross(b.normalized()) * absf(v) * .08 * signf(v); if crash.off_bike(d, b, absf(v) * hard): return
			if hard > .5 and absf(v) > 4.: v *= -.16
			else: v *= 1. - .85 * hard
		var q: Vector2 = pos + Vector2.from_angle(d.a) * signf(go) * k.long * .45; if campus.floor_at(q.x, q.y) > d.z + .35 * k.long: pos = was; d.a = was_a; v = 0.
	d.v = v; d.hit -= dt
	if d.slip != Vector2.ZERO or absf(d.w) > .01: # sliding sideways and turning after a blow
		var was := pos; pos += d.slip * dt; d.a = wrapf(d.a + d.w * dt, -PI, PI); for e in [E, -E]: var h: Vector2 = pos + Vector2.from_angle(d.a) * e; pos += campus.push(h, R, []) - h
		if pos.distance_to(was) > 1.: pos = was
		d.slip = d.slip.move_toward(Vector2.ZERO, dt * 9.); d.w = move_toward(d.w, 0., dt * 3.6)
	crash.mine(d, box); if drive == null: return
	fx.skid(d, k, f, dt)
	for q in d.car.wheels.slice(0, 1): d.car.body.material_override.set_shader_parameter("braking", 1. if f * signf(d.v) < 0. or (f < 0. and d.v > .3) or d.stop else 0.)
	keep_in(); place_car(dt, a)
	if looked > 1.1 and absf(v) > .8: yaw += wrapf(d.a - yaw, -PI, PI) * minf(1., dt * (1.6 + absf(v) * .12)); if mode == 0: pitch += (.17 - pitch) * minf(1., dt * 1.5)
func place_car(dt: float, a: float):
	var d: Dictionary = drive; var k: Dictionary = rides[d.o.type]; var c := Vector2.from_angle(d.a); var side := c.orthogonal() * -1.; if side.dot(Vector2(-c.y, c.x)) < 0.: side = -side
	var l: float = k.base / 2.; var w: float = k.wide * .42; var h := []
	for q in [c * l + side * w, c * l - side * w, -c * l + side * w, -c * l - side * w]: h.append(campus.floor_at(pos.x + q.x, pos.y + q.y))
	var F: float = (h[0] + h[1]) / 2.; var B: float = (h[2] + h[3]) / 2.; var e := minf(1., dt * 12.) if dt > 0. else 1.
	d.z += ((F + B) / 2. - d.z) * e; d.pit += (atan2(F - B, k.base) - d.pit) * e; d.rol += (atan2((h[1] + h[3] - h[0] - h[2]) / 2., 2. * w) - d.rol) * e; z = d.z; face = d.a
	var g: Node3D = d.car.g; g.position = Vector3(pos.x, d.z, -pos.y); g.basis = Basis(Vector3.UP, d.a) * Basis(Vector3.BACK, d.pit) * Basis(Vector3.RIGHT, d.rol)
	if d.o.type == "bike": # leans into the bend, and the legs turn the crank
		d.hung = lerpf(d.hung, clampf(atan(d.v * absf(d.v) * tan(d.st) / k.base / 9.8), -.5, .5), minf(1., dt * 6.)); g.basis *= Basis(Vector3.RIGHT, -d.hung); if a > .2 or (absf(d.v) > .4 and hud.gas): d.pedal += d.v * dt / .33 / 2.1
		d.car.crank.rotation.z = -d.pedal
	else: # the body sits on springs: it leans out of a bend, dips when braking, and rocks after a blow
		var s: Array = d.sway; var goal := [clampf(d.v * d.v * tan(d.st) / k.base * .0085, -.075, .075), clampf(a * .0055, -.05, .04), 0.]; var n := 2; for i in n: for j in 3: var h2 := minf(dt, .06) / n; s[j * 2 + 1] += ((goal[j] - s[j * 2]) * 95. - s[j * 2 + 1] * 6.5) * h2; s[j * 2] = clampf(s[j * 2] + s[j * 2 + 1] * h2, -.16, .16)
		d.car.body.basis = Basis(Vector3.RIGHT, s[0]) * Basis(Vector3.BACK, s[2 * 1]); d.car.body.position.y = s[4]
	for q in d.car.wheels: q[1].rotation.z -= d.v * dt / q[3]; if q[2]: q[0].rotation.y = d.st
	d.car.body.material_override.set_shader_parameter("headlights", 1. if dim else 0.)

# ---------- camera
func blocked(p: Vector2, h: float) -> bool:
	if indoors: return indoors.solid(p, h)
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
		low += ((.45 if moves.duck else .5 if moves.rest in ["bench", "ground"] else 0.) - low) * minf(1., dt * 5.); var top: float = z + 1.55 - low; var d := 2.7 if indoors else 4.3 if moves.rest != "dance" else 5.; var side := Vector2(c.y, -c.x) * (.45 if not indoors else .28); var ahead := 3.
		if drive: var k: Dictionary = rides[drive.o.type]; top = drive.z + k.high + .1; d = k.long + 3.4 + minf(1.2, absf(drive.v) * .06) - (1.6 if drive.o.type == "bike" else 0.); side = Vector2.ZERO; ahead = 4.; cam.fov = 58. + minf(9., absf(drive.v) * .45)
		var t := .6 if not drive else 2.; var full := d
		while t <= full:
			if blocked(pos - c * q * t + side, top + s * t): d = maxf((.9 if not indoors else .5) if not drive else 2.6, t - .4); break
			t += .35
		# move in at once when something is in the way, drift back out gently
		cam_d = d if d < cam_d or not ease else cam_d + (d - cam_d) * minf(1., dt * 3.); var p := pos - c * q * cam_d + side; at = Vector3(p.x, top + s * cam_d, -p.y); if cam_d < (1.3 if not indoors else .75) and not drive: man.visible = false
		to = Vector3(pos.x + c.x * ahead, top - (.25 if drive else 0.) - s * 2.35, -pos.y - c.y * ahead)
	if fx.shake > 0.: var j := fx.jolt(); at += j; to += j * 2.
	cam.position = at; cam.look_at(to); hills.position = Vector3(at.x, 0, at.z); RenderingServer.global_shader_parameter_set("walker", Vector3(pos.x, z, -pos.y))
func show_man(dt: float, mv: float):
	if passing: man.position = Vector3(pos.x, z, -pos.y); man.rotation = Vector3(0, face, 0); return
	if not doors.on.is_empty(): man.position = Vector3(pos.x, z, -pos.y); man.rotation = Vector3(0, face, 0); return
	if drive:
		if mode == 0 and rides[drive.o.type].open: var e: Array = rides[drive.o.type].seat; var p := pos + Vector2(e[0], e[1]).rotated(drive.a); man.sit(); man.basis = Basis(Vector3.UP, drive.a); man.position = Vector3(p.x, drive.z + e[2] - man.hips() + .07, -p.y)
		if mode == 0 and drive.o.type == "bike": man.cycle(drive.pedal, -drive.st, absf(drive.v) < .3 and not hud.gas); var G: Transform3D = drive.car.g.transform; man.transform = G * Transform3D(Basis.IDENTITY, Vector3(Bike.INFO.seat[0], Bike.INFO.seat[2] + .06 - man.hips(), 0.))
		return
	if mode == 2: return
	var pull := (vel - vel_was) / maxf(dt, .005); vel_was = vel; pull = pull.rotated(-face); lean = lean.lerp(Vector2(clampf(pull.x * .016 + mv * .006, -.13, .17), clampf(pull.y * .018, -.16, .16)) * (0. if air or not moves.idle() else 1.), minf(1., dt * 7.)) # the body leans forward when starting, back when stopping, and into a turn
	man.position = Vector3(pos.x, z, -pos.y); man.basis = Basis(Vector3.UP, face); man.position.y += moves.lift; man.look = clampf(wrapf(yaw - face, -PI, PI), -1.1, 1.1) * float(mv < 4.); man.animate(dt, mv, air, turning, moves.duck); man.basis = man.basis * Basis(Vector3.BACK, -lean.x) * Basis(Vector3.RIGHT, -lean.y) * moves.lie(); moves.pose(); if not indoors and moves.idle() and not air and mode == 0: man.stand_on(campus, z, dt)
func set_mode(m: int):
	if not doors.on.is_empty() or (indoors and m == 2): m = 0 if mode else 1
	if drive and mode == 2: pos = Vector2(drive.car.g.position.x, -drive.car.g.position.z)
	mode = m; if m == 2: high = 70.; pitch = .2
	else:
		pitch = .12; if not drive: free_spot()
	apply_reach()
func free_spot(): # never land inside a building
	var r := 0.
	while r < 60.:
		for a in 12: var p := pos + Vector2.from_angle(a * PI / 6.) * r; var q := campus.push(p, .5, []); if not campus.inside(p.x, p.y) and not campus.inside(q.x, q.y): around_at = Vector2(1e9, 0); pos = q; q = campus.push(q, .5, near_rides()); pos = pos if campus.inside(q.x, q.y) else q; z = campus.floor_at(pos.x, pos.y); air = false; vz = 0.; return
		r += 1.5
func go(x: float, y: float, turn = null):
	if drive: if mode == 2: set_mode(0)
	if drive: leave()
	if indoors: go_out(true)
	doors.cancel(); crash.reset(); fx.reset(); moves.clear(); people.reset(); traffic.reset(); beasts.reset(); vel = Vector2.ZERO; pos = Vector2(x, y); if turn != null: yaw = turn; face = yaw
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
	if not dim: RenderingServer.global_shader_parameter_set("beam", Vector4.ZERO); return
	if lamp_at.distance_squared_to(pos) > 25.:
		lamp_at = pos; var p := Vector3(pos.x, z, -pos.y); var l := []
		for q in campus.d.lamps: var e: float = p.distance_squared_to(q); if e < 22500.: l.append([e, q])
		l.sort_custom(func(a, b): return a[0] < b[0]); for i in 5: RenderingServer.global_shader_parameter_set("lamp%d" % i, l[i][1] if i < l.size() else Vector3(0, -999, 0))
	var c := Vector2.from_angle(drive.a) if drive else Vector2.ZERO; RenderingServer.global_shader_parameter_set("beam", Vector4(pos.x + c.x * drive.o.hl, drive.z + .8, -pos.y - c.y * drive.o.hl, 1.) if drive else Vector4.ZERO)
	var over := Vector2.from_angle(yaw) * -1.2; RenderingServer.global_shader_parameter_set("lamp5", Vector3(pos.x + over.x, z + 2.7, -pos.y - over.y) if indoors else Vector3(0, -999, 0)) # the tubes light people in the room
	if drive: RenderingServer.global_shader_parameter_set("beam_to", Vector3(c.x, -.045 + sin(drive.pit), -c.y).normalized())

func save():
	if campus and playing: cfg.set_value("s", "place", [pos.x, pos.y, yaw])
	cfg.set_value("s", "level", level); cfg.set_value("s", "auto", auto); cfg.save("user://settings.cfg")
func _notification(w: int):
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_WM_CLOSE_REQUEST: save(); if hud: hud.let_go()
	if w == NOTIFICATION_WM_GO_BACK_REQUEST: hud.back()
