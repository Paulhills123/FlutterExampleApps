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
			for i in 6:
				var b := Animals.Beast.new(); b.kind = i % 3; b.p = g.pos + c * (4.2 + 1.5 * (i / 3)) + s * (i % 3 - 1) * .75; b.home = b.p; b.z = g.campus.floor_at(b.p.x, b.p.y); b.a = g.yaw + (1.2 if i < 3 else -2.); b.t = 99.; b.size = 1.55 if b.kind == 2 else 1.
				b.tone = [Color(.97, .97, .94), Color(.62, .5, .46), Color.WHITE][b.kind]; b.v = .3 if i > 2 else 0.; b.goal = b.v; b.way = b.a; if i > 3: b.rise = .3; b.fly = .2
				g.beasts.all.append(b)
			g.pos -= c * 30.; g.beasts.here = g.pos; g.man.visible = false; g.beasts.step(.03); g.cam.position = Vector3(g.pos.x + c.x * 31.4, g.z + 1., -g.pos.y - c.y * 31.4); g.cam.look_at(Vector3(g.pos.x + c.x * 35., g.z + .25, -g.pos.y - c.y * 35.)); await snap("animals"); g.set_process(true); g.hud.visible = true; g.man.visible = true; g.beasts.reset(); continue
		if v[0].begins_with("do:"): # a move from the menu, for as many pictures as given: do:dance:30
			var p := v[0].split(":"); g.hud.let_go(); g.moves.do(p[1]) if p[1] not in ["jump", "crouch"] else g.moves.call(p[1]); await wait(int(p[2])); await snap(q.replace(":", "_")); continue
		if v[0].begins_with("bike"): # riding: bike0 from the side, bike1 from behind while moving
			await ride("bike"); g.go(-1100, -612, 0.); var B: Dictionary = g.parked.filter(func(o): return o.type == "bike")[0]; B.p = g.pos + Vector2(0, -1.1); B.a = 0.; B.z = g.campus.floor_at(B.p.x, B.p.y); g.settle(B); g.around_at = Vector2(1e9, 0); g.use(); await wait(260); if v[0] == "bike1": g.hud.held[9] = "gas"; await wait(75); g.hud.stick.x = .5; await wait(14)
			else: g.yaw = g.drive.a + PI / 2.; g.pitch = .1; g.looked = -99.; await wait(6)
			await snap(v[0]); g.hud.let_go(); if v[0] == "bike0": g.drive.pedal = 1.6; g.hud.gas = true; g.yaw = g.drive.a + PI / 2.; await wait(2); await snap("bike0b"); g.hud.gas = false
			continue
		if v[0].begins_with("study"): # study:tasks|work|map|quiz|gauge|food, study:way, study:keke
			var d: Desk = g.hud.desk; var s: Study = g.study; var w: String = v[0].get_slice(":", 1); s.restart()
			match w:
				"tasks": d.show_tasks()
				"work": d.show_work()
				"map": g.go(-100, -230, 0.); d.show_map(); d.choose(Vector2(259, 270))
				"quiz": d.quiz("maths", func(_p): pass)
				"gauge": d.work("Turning a shaft", func(_p): pass)
				"food": d.food("Restaurant", Tasks.FOOD)
				"way": g.go(-100, -230, 0.); s.goal = {p = Vector2(124, -80), name = "Library"}; s.step(.01); s.step(.3); g.yaw = (s.way[1] - s.way[0]).angle(); await wait(12); g.yaw = (s.way[2] - s.way[1]).angle()
				"race": s.begin_race(Tasks.RACES[2])
				"keke": g.go(-100, -230, 0.); s.work_keke(); g.go(s.guest.p.x + cos(s.guest.a) * 5., s.guest.p.y + sin(s.guest.a) * 5., s.guest.a + PI); s.now = s.now
			await wait(14); await snap("study_" + w); d.shut(); s.stop(); s.goal = {}; continue
		if v[0].begins_with("ball"): # ball:match|goal|pens|save|page
			var B: Football = g.ballgame; var w: String = v[0].get_slice(":", 1); g.go(B.C.x, B.C.y, PI / 2.)
			match w:
				"match": B.begin("match", 1); await wait(110)
				"goal": B.begin("match", 1); await wait(70); B.owner_ = B.me; B.state = "play"; B.give = -1; g.pos = B.C + Vector2(2, 32); await wait(6); B.men[5].p = Vector2(30, -10); B.shoot(B.me, 2.8, .5); await wait(26)
				"pens": B.begin("pens"); await wait(8); B.aim_x = 2.2; B.press("kick", true); B.hold = .5; await wait(3)
				"save": B.begin("pens"); await wait(8); B.aim_x = 1.4; B.press("kick", true); B.hold = .4; B.press("kick", false); B.men[0].side = 1.; await wait(11)
				"page": g.hud.desk.show_football(); await wait(5)
			await snap("ball_" + w); g.hud.desk.shut(); B.stop(""); continue
		if v[0] == "moon": var md := Weather.moon_at(g.weather.moment()); g.set_mode(1); g.yaw = Vector2(md.x, -md.z).angle(); g.pitch = -asin(md.y) * .7; g.cam_d = 1.; await wait(6); await snap("moon"); g.set_mode(0); continue
		if v[0].begins_with("knock"): # thrown over, seen from the side: knock:<pictures>
			g.set_level(3); g.moves.knock(Vector2.from_angle(g.yaw + PI / 2.) * 7.); for i in 5: await wait([8, 14, 40, 22, 16][i]); await snap("knock%d" % i)
			continue
		if v[0].begins_with("enter"): # getting into a vehicle, seen from the side: enter:sedan
			var ty: String = v[0].split(":")[1]; if g.drive: g.leave()
			await ride(ty); var o = g.reach(); g.use(); g.yaw = o.a - 1.9; g.pitch = .1; g.looked = -99.
			for i in 7: await wait(14); print(g.doors.on.get("part"), " ", g.drive != null); await snap("%s%d" % [ty, i])
			g.use(); await wait(20); await snap(ty + "_out"); await wait(70); print("out ", g.drive == null, " ", g.doors.on.is_empty()); continue
		if v[0].begins_with("door:"): # through the door of a building, seen from outside
			var home = null; for b in g.campus.d.buildings: if b.n != "" and v[0].substr(5) in b.n: home = b; break
			var l := Rooms.doors_of(home); var e: Array = l[l.size() / 2]; var o := Vector2(e[1].y, -e[1].x); g.go(e[0].x + o.x * 1.6, e[0].y + o.y * 1.6, (-o).angle() + .5); await wait(20); g.use()
			for i in 4: await wait(6); await snap("door%d" % i)
			await wait(30); g.go_out(true); continue
		if v[0].begins_with("crowd:"): # people close by
			var home: Array = g.campus.d.places[int(v[0].substr(6))]; g.go(home[1], home[2], home[3]); await wait(60)
			for s in g.people.folk.slice(0, 5): s.p = g.pos + Vector2.from_angle(g.yaw + [.35, -.3, .15, -.1, .5][g.people.folk.find(s)]) * [2.2, 2.6, 4., 3.4, 3.][g.people.folk.find(s)]; s.a = g.yaw + g.people.folk.find(s) * 1.1; s.job = 1; s.clip = [0, 3, 4, 5][randi() % 4]; s.bag = true; s.hello = 0.
			await wait(4); await snap("crowd"); continue
		if v[0].begins_with("kinds:"): # one picture from the door of each kind of room, four from the given number on: kinds:B0489:0:0 (building, first kind, which door)
			var w := v[0].split(":"); g.hud.visible = false; g.man.visible = false
			for b in g.campus.d.buildings: if b.id == w[1]:
				var l := Rooms.doors_of(b); g.enter([b, l[int(w[3])]], true); var R: Rooms = g.indoors; var got := []
				for f in R.lv: R.ensure(f); for r in R.floors[f].rooms: if r[4] not in ["hall", "corridor"] and not got.any(func(e): return e[1][4] == r[4]): got.append([f, r])
				for e in got.slice(int(w[2]) * 4, int(w[2]) * 4 + 4):
					var r: Array = e[1]; var far: bool = r[1] > .3; R.show_floor(e[0]); g.pos = R.to(r[0] + .5, r[1] + .6 if far else r[3] - .6); g.z = R.z0 + e[0] * R.FH; await wait(4); g.set_process(false)
					var c := R.P(r[0] + .45 if false else r[2] - .4, r[1] + .5 if far else r[3] - .4, e[0] * R.FH + 1.9); g.cam.position = c; g.cam.look_at(R.P(r[0] + .5, lerpf(r[1], r[3], .62 if far else .38), e[0] * R.FH + .7)); g.cam.fov = 78.; await snap("k_%s_%d_%s" % [w[1], int(w[3]), r[4]]); g.set_process(true)
				break
			g.hud.visible = true; g.man.visible = true; continue
		if v[0].begins_with("in:"): # inside a building by its number or part of its name: in:B0001, in:Nkrumah. With :up on the next floor, with :u:w:turn at a place
			var w := v[0].split(":"); if g.indoors: g.go_out(true)
			for b in g.campus.d.buildings: if b.id == w[1] or (b.n != "" and w[1] in b.n):
				var l := Rooms.doors_of(b); print(b.id, " ", b.n, " doors ", l.size(), " z0 ", b.z0, " H ", b.H); if l.is_empty(): break
				g.enter([b, l[l.size() / 2]], true); if not g.indoors: print("does not fit"); break
				var R: Rooms = g.indoors; print("space ", R.u0, " ", R.u1, " ", R.deep, " floors ", R.lv, " ", R.kind, " rooms ", R.floors[0].rooms.size(), " stair ", R.stair); await wait(30); await snap("in_%s_0" % w[1]); g.yaw += PI; await wait(20); await snap("in_%s_back" % w[1])
				for i in R.floors[0].rooms.size(): # a look into one of each kind of room
					var r: Array = R.floors[0].rooms[i]; if i and R.floors[0].rooms.slice(0, i).any(func(q): return q[4] == r[4]): continue
					var e := Vector2(lerpf(r[0], r[2], .85), lerpf(r[1], r[3], .5)); e = R.moved(e, .3, 0); g.pos = R.to(e.x, e.y); g.yaw = R.ux.angle() + PI + .25; g.pitch = .1; await wait(20); await snap("in_%s_%s_%d" % [w[1], r[4], R.floors[0].rooms.find(r)])
				if R.lv > 1: g.pos = R.to(R.stair[0] + 1., R.stair[1] - .8); g.yaw = R.ux.angle() + .5; await wait(20); await snap("in_%s_stairs" % w[1]); g.z = R.z0 + R.FH; await wait(30); await snap("in_%s_up" % w[1])
				break
			continue
		if v[0].begins_with("crash"): # drives into the next vehicle: crash:sedan:12
			var w := v[0].split(":"); if g.drive: g.leave()
			var o = await ride(w[1]); g.board(o, true); g.looked = -99.; var mate = null
			for e in g.parked: if e != o and e.type != "keke" and (mate == null or e.p.distance_to(o.p) < mate.p.distance_to(o.p)) and e.p.distance_to(o.p) > 5.: mate = e
			var n: Vector2 = Vector2.from_angle(mate.a + .5); g.pos = mate.p - n * 11. + n.orthogonal() * .7; g.drive.a = n.angle(); g.drive.v = float(w[2]); g.around_at = Vector2(1e9, 0); g.yaw = n.angle() + 1.1; g.pitch = .25
			for i in 60: await wait(1); if g.drive.hit > 0.: break
			await wait(4); await snap("%s_hit" % w[1]); await wait(50); await snap("%s_after" % w[1]); g.yaw = g.drive.a + 2.6; await wait(20); await snap("%s_front" % w[1]); print("dents ", g.drive.o.dents, mate.dents, " hurt ", g.drive.o.hurt); continue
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
