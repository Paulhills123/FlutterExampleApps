# Two copies of the game play together. Run both at once, "a" first:
# godot --headless --path android -s res://tests/online.gd -- a wifi      (a starts a game on this computer, b joins it)
# godot --headless --path android -s res://tests/online.gd -- b wifi
# With ws://127.0.0.1:8080 in place of wifi both use ../server (npm start there first).
extends SceneTree
var g; var bad := 0; var who := ""
func _init(): run()
func check(n: String, ok: bool, more = ""): print(who, " ", "ok   " if ok else "FAIL ", n, "  ", more); if not ok: bad += 1
func until(f: Callable, secs: float) -> bool:
	var t := Time.get_ticks_msec(); while Time.get_ticks_msec() - t < secs * 1000.:
		if f.call(): return true
		await process_frame
	return false
func run():
	Engine.max_fps = 60; await process_frame; change_scene_to_file("res://main.tscn"); await process_frame; await process_frame; g = current_scene; while g.hud.stage == 0: await process_frame
	Engine.max_fps = 30; var arg := OS.get_cmdline_user_args(); who = arg[0]; var a := who == "a"; var net: Net = g.net; g.auto = false; g.weather.choose_kind("Sunny"); g.set_time(1); g.cfg.set_value("net", "name", "Ada  <b>" if a else "Paul"); g.cfg.set_value("net", "look", [3, 2] if a else [0, 1]); g.people.want = 0; g.traffic.want = 0; g.hud.play()
	var car: Dictionary = g.parked.filter(func(o): return o.type == "sedan")[0]; g.go(car.p.x - sin(car.a) * 1.7 + (0. if a else 4.), car.p.y + cos(car.a) * 1.7, car.a); g.people.want = 0
	if arg[1] == "wifi":
		if a: net.host()
		else: await until(func(): return false, 2.); net.listen(true); check("sees the game on the network or not (information only)", true, str(await until(func(): return not net.games.is_empty(), 3.))); net.join_wifi("127.0.0.1")
	else: net.url = arg[1]; net.dial()
	check("joined", await until(func(): return net.on(), 20.), net.says)
	check("sees the friend", await until(func(): return net.list.size() == 1 and net.list[0].here and net.list[0].dist < 60., 20.)); if net.list.is_empty(): quit(1); return
	var f: Net.Friend = net.list[0]; check("name and look", f.name == ("Paul" if a else "Ada b") and f.look == ([0, 1] if a else [3, 2]), [f.name, f.look]); await until(func(): return false, 1.)
	if a: # walks, dances, speaks, drives, then goes away
		var n: int = g.parked.find(car); net.say(2); g.moves.do("dance"); await until(func(): return false, 3.); g.moves.get_up(); await until(func(): return false, 1.)
		g.hud.stick = Vector2(0, 1); g.hud.run = true; await until(func(): return false, 3.); g.hud.let_go(); g.go(car.p.x - sin(car.a) * 1.7, car.p.y + cos(car.a) * 1.7, car.a); await until(func(): return false, 1.); g.use(); check("sits in the car", await until(func(): return g.drive != null, 8.))
		g.hud.gas = true; var from: Vector2 = g.pos
		for i in 90: g.hud.gas = true; await process_frame
		g.hud.gas = false; g.drive.v = 0.; await until(func(): return false, 2.); print("a drove ", g.pos.distance_to(from), " m, vehicle ", n); g.use(); check("gets out again", await until(func(): return g.drive == null and g.doors.on.is_empty(), 8.)); await until(func(): return false, 3.); net.leave(); check("left", net.state == "off")
	else:
		check("reads the words", await until(func(): return f.word == "Follow me", 6.)); check("sees dancing", await until(func(): return f.body.clip == 17, 6.)); var p := f.p; check("sees running", await until(func(): return f.body.clip == 11, 9.)); var worst := 0.; var last := f.p
		for i in 40:
			await process_frame
			if f.p.distance_to(last) < 10.: worst = maxf(worst, f.p.distance_to(last))
			last = f.p
		check("moves smoothly", worst < .6, "largest step %.2f m" % worst); check("sees driving", await until(func(): return f.ride > 0, 12.)); check("the parked car is taken", car.gone and f.car != null); var c0: Vector2 = car.p
		check("got out", await until(func(): return f.ride == 0, 15.)); check("the car stays where it was left", not car.gone and car.p.distance_to(c0) > 1., "%.1f m away" % car.p.distance_to(c0)); check("friend is gone from the list", await until(func(): return net.list.is_empty(), 12.))
	print(who, " problems: ", bad); quit(bad)
