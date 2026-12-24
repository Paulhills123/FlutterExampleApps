# Takes pictures of the game. godot --path android --rendering-driver opengl3 --fixed-fps 30 --resolution 1280x720 -s res://tests/look.gd -- <folder> view,view...
extends SceneTree
var g; var dir := ""
func _init(): run()
func snap(n: String):
	RenderingServer.render_loop_enabled = true; await process_frame; await process_frame; await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir + "/" + n + ".png"); print(n, " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " triangles ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
func wait(n: int): # drawing is switched off meanwhile, which is much quicker
	RenderingServer.render_loop_enabled = false; for i in n: await process_frame
	RenderingServer.render_loop_enabled = true
func ride(type: String):
	for o in g.parked: if o.type == type and not g.campus.inside(o.p.x, o.p.y):
		var p: Vector2 = o.p + Vector2(0, o.hw + .8).rotated(o.a); if g.campus.inside(p.x, p.y): continue
		g.go(p.x, p.y, o.a); await wait(3); if g.reach() == o: return o
func run():
	var a := OS.get_cmdline_user_args(); dir = a[0]; DirAccess.remove_absolute("user://settings.cfg"); var t := Time.get_ticks_msec(); await process_frame; change_scene_to_file("res://main.tscn"); await process_frame; await process_frame; g = current_scene
	while g.hud.stage == 0: await process_frame
	print("load ms ", Time.get_ticks_msec() - t); g.auto = false; g.weather.choose_kind("Sunny"); g.set_time(0)
	for q in a[1].split(","):
		var v := q.split("@"); if v.size() > 1: g.weather.choose_hour(float(v[1])) if "." in v[1] else g.set_time(int(v[1]))
		if v.size() > 2: g.weather.choose_kind(v[2])
		if v[0] == "start": await wait(5); await snap("start"); continue
		if g.hud.stage == 1: g.hud.play()
		g.hud.tip = 9. if v[0] != "gate" else 0.; g.set_level(int(OS.get_environment("LEVEL")) if OS.has_environment("LEVEL") else 4)
		if v[0].begins_with("cast"): # everybody in a row, each doing something else. cast0 near shapes, cast1 far shapes
			g.set_process(false); g.people.folk.clear(); g.people.riders.clear(); g.hud.visible = false; var c := Vector2.from_angle(g.yaw); var s := Vector2(c.y, -c.x)
			for i in 55: var o: Crowd.Someone = g.people.somebody(); o.who = i / 11; o.clip = i % 11; o.t = 1.1; o.p = g.pos + c * (3. + (4 - i / 11) * 1.6) + s * (i % 11 - 5) * .95; o.z = g.campus.floor_at(o.p.x, o.p.y); o.a = g.yaw + PI + .4; g.people.folk.append(o)
			g.cam.position = Vector3(g.pos.x - c.x * 3., g.z + 3.4, -g.pos.y + c.y * 3.); g.cam.look_at(Vector3(g.pos.x + c.x * 5., g.z + .7, -g.pos.y - c.y * 5.)); g.man.visible = false; g.level = 5 if v[0] == "cast0" else -1; g.people.show_all()
			await snap(v[0]); g.level = 4; g.set_process(true); g.hud.visible = true; continue
		if v[0] == "animals": # one of each kind in front of the camera
			g.set_process(false); g.hud.visible = false; g.beasts.all.clear(); var c := Vector2.from_angle(g.yaw); var s := Vector2(c.y, -c.x)
			for i in 12:
				var b := Animals.Beast.new(); b.kind = i % 6; b.p = g.pos + c * (4.2 + 1.5 * (i / 6)) + s * (i % 6 - 2.5) * .75; b.home = b.p; b.z = g.campus.floor_at(b.p.x, b.p.y); b.a = g.yaw + (1.2 if i < 6 else -2.); b.t = 99.; b.size = .42 if b.kind == 2 else 1.
				b.tone = [Color(.52, .42, .34), Color(.6, .42, .3), Color(.93, .85, .62), Color.WHITE, Color(.97, .97, .94), Color(.62, .5, .46)][b.kind]; b.v = .3 if i > 5 else 0.; b.goal = b.v; b.way = b.a; if i > 9: b.rise = .3; b.fly = .2
				g.beasts.all.append(b)
			g.pos -= c * 30.; g.beasts.here = g.pos; g.man.visible = false; g.beasts.step(.03); g.cam.position = Vector3(g.pos.x + c.x * 31.4, g.z + 1., -g.pos.y - c.y * 31.4); g.cam.look_at(Vector3(g.pos.x + c.x * 35., g.z + .25, -g.pos.y - c.y * 35.)); await snap("animals"); g.set_process(true); g.hud.visible = true; g.man.visible = true; g.beasts.reset(); continue
		if v[0].begins_with("do:"): # a move from the menu, for as many pictures as given: do:dance:30
			var p := v[0].split(":"); g.hud.let_go(); g.moves.do(p[1]) if p[1] not in ["jump", "crouch"] else g.moves.call(p[1]); await wait(int(p[2])); await snap(q.replace(":", "_")); continue
		match v[0]:
			"list": g.hud.let_go(); g.hud.press("moves", true); await wait(3); await snap("list"); g.hud.press("moves", true); continue
			"traffic": # beside the nearest moving vehicle
				await wait(60); var b = null; for r in g.traffic.rides: if b == null or r.p.distance_to(g.pos) < b.p.distance_to(g.pos): b = r
				var f := Vector2.from_angle(b.a); g.set_mode(0); g.pos = b.p + f * 11. + Vector2(-f.y, f.x) * -5.5; g.z = g.campus.floor_at(g.pos.x, g.pos.y); g.yaw = b.a + 2.6; g.looked = -9.; await wait(12)
			"sit": var b: Array = g.campus.d.benches[8]; g.go(b[0], b[1]); g.yaw = b[3] + PI / 2 + .5; g.use(); g.looked = -9.; await wait(70)
			"live": # the real sky now. Needs internet; HTTPS_PROXY is used if set
				var px := OS.get_environment("HTTPS_PROXY").trim_prefix("http://").trim_suffix("/").split(":"); if px.size() == 2: for h in [g.weather.ask_sky, g.weather.ask_dust]: h.set_https_proxy(px[0], int(px[1]))
				if OS.has_environment("FAKE"): g.weather.sky_url = "http://127.0.0.1:8199/" + OS.get_environment("FAKE"); g.weather.dust_url = "http://127.0.0.1:8199/dust"; for h in [g.weather.ask_sky, g.weather.ask_dust]: h.set_http_proxy("", -1)
				g.weather.tried = -1e9; g.weather.choose_hour(-1.); g.weather.choose_kind(""); var t0 := Time.get_ticks_msec(); while (g.weather.real.is_empty() or g.weather.dust == 0.) and Time.get_ticks_msec() - t0 < 20000: await process_frame
				await wait(20); print(g.weather.report(), " dust ", g.weather.dust, " ", g.weather.real); g.hud.open_menu(); await snap("live_menu"); g.hud.close_menu()
			"menu": g.hud.open_menu(); await snap("menu"); g.hud.close_menu(); continue
			"walk", "jog", "sprint": g.hud.stick = Vector2(0, .5 if v[0] == "walk" else 1.); g.hud.stick_id = 5; g.hud.run = v[0] == "sprint"; await wait(26)
			"side": g.hud.stick = Vector2(1, 0); g.hud.stick_id = 5; await wait(12)
			"front": g.hud.let_go(); g.yaw = g.face + 2.7; g.pitch = .06; await wait(20)
			"sedan", "suv", "bus", "keke": if g.drive: g.leave()
			"drive": g.hud.gas = true; await wait(45)
			"turn": g.hud.stick = Vector2(.7, 0); g.hud.stick_id = 5; await wait(15)
			"eye": g.set_mode(1); await wait(3)
			"drone": g.set_mode(2); await wait(10)
			"back": g.hud.let_go(); g.set_mode(0)
			_: g.hud.let_go(); if g.mode: g.set_mode(0)
		if v[0] in ["sedan", "suv", "bus", "keke"]: g.hud.let_go(); await ride(v[0]); await snap(v[0] + "_by"); g.use(); g.yaw += .6; g.looked = 0.; await wait(4)
		for p in g.campus.d.places: if p[0].to_lower().begins_with(v[0].replace("_", " ")): g.go(p[1], p[2], p[3])
		if v[0].begins_with("up"): var p := v[0].substr(2).split(":"); g.go(float(p[0]), float(p[1]), float(p[2])); g.set_mode(2); g.high = float(p[3]); g.pitch = float(p[4]); await wait(6)
		if v[0].begins_with("xy"): var p := v[0].substr(2).split(":"); g.go(float(p[0]), float(p[1]), float(p[2]))
		await wait(7); await snap(q.replace(":", "_").replace("@", "-").replace(" ", ""))
	quit()
