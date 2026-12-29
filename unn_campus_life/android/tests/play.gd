# Walks along every road and drives every kind of vehicle at random, then lists where the player got stuck or ended inside a building.
# godot --headless --path android -s res://tests/play.gd -- walk|drive
extends SceneTree
var g
func _init(): run()
func out(p: Vector2) -> bool: var c = g.campus; return p.x < c.gx0 + 31. or p.x > c.gx0 + 2823. or p.y < c.gy0 - 2179. or p.y > c.gy0 - 31.
func deep(p: Vector2) -> bool: # the building squares are 1.25 m wide, so only count points well inside
	for a in [Vector2(1.3, 0), Vector2(-1.3, 0), Vector2(0, 1.3), Vector2(0, -1.3)]: if not g.campus.inside(p.x + a.x, p.y + a.y): return false
	return g.campus.inside(p.x, p.y)
func run():
	await process_frame; change_scene_to_file("res://main.tscn"); await process_frame; await process_frame; g = current_scene
	while g.hud.stage == 0: await process_frame
	g.weather.choose_kind(OS.get_environment("SKY") if OS.has_environment("SKY") else "Sunny"); g.set_time(1)
	g.hud.play(); g.set_process(false); var dt := 1. / 30.; var t0 := Time.get_ticks_msec(); var bad := []
	if OS.get_cmdline_user_args()[0] == "walk":
		var roads: Array = JSON.parse_string(FileAccess.get_file_as_string("res://../game/campus.json")).roads; var n := 0; var steps := 0
		for r in roads:
			var l: Array = r[0]; var p := Vector2(l[0], l[1]) / 10.; if g.campus.inside(p.x, p.y) or out(p): continue
			g.pos = p; g.z = g.campus.floor_at(p.x, p.y); g.air = false; g.vel = Vector2.ZERO; n += 1
			for i in range(2, l.size(), 2):
				var q := Vector2(l[i], l[i + 1]) / 10.; if out(q): break
				var left: float = g.pos.distance_to(q) / 6. * 1.6 + 2.; g.hud.stick = Vector2(0, 1); g.hud.run = true
				while g.pos.distance_to(q) > 1.5 and left > 0.: g.moves.wind = 1.; g.yaw = (q - g.pos).angle(); g.step(dt); left -= dt; steps += 1
				if g.pos.distance_to(q) > 2.5: bad.append([g.pos.round(), q.round()]); g.pos = q; g.z = g.campus.floor_at(q.x, q.y)
		print("walked ", n, " roads, ", steps, " steps, ", (Time.get_ticks_msec() - t0) * 1000 / steps, " microseconds each. stuck: ", bad.size(), " ", bad)
	else:
		var rng := RandomNumberGenerator.new(); rng.seed = 5; var far := 0.; var n := 0; var steps := 0
		for type in ["sedan", "suv", "bus", "keke"]:
			var l: Array = g.parked.filter(func(o): return o.type == type)
			for i in 12:
				var o: Dictionary = l[rng.randi() % l.size()]; g.board(o, true); n += 1; var worst := 0.; var s0 := far
				for k in 20:
					g.hud.gas = rng.randf() < .8; g.hud.brake = not g.hud.gas; g.hud.stick = Vector2(rng.randf_range(-1, 1), 0)
					for j in 24:
						var a: Vector2 = g.pos; g.steer(dt); steps += 1; far += a.distance_to(g.pos); worst = maxf(worst, a.distance_to(g.pos) / dt)
						for e in [-.45, 0., .45]: var q: Vector2 = g.pos + Vector2.from_angle(g.drive.a) * e * o.hl * 2.; if deep(q): bad.append([type, g.pos.round()])
				if worst > g.rides[type].top + 8.: bad.append([type, "jumped", worst])
				if far - s0 < 6.: print('drove little ', type, ' ', o.p.round(), ' ', far - s0)
				g.leave(); if g.campus.inside(g.pos.x, g.pos.y): bad.append([type, "got out inside a building", g.pos.round()])
		print("drove ", n, " trips, ", roundi(far), " m, ", (Time.get_ticks_msec() - t0) * 1000 / steps, " microseconds a step. problems: ", bad.size(), " ", bad.slice(0, 12))
	quit()
