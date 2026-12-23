# Takes pictures of the game. godot --path android --rendering-driver opengl3 --fixed-fps 30 --resolution 1280x720 -s res://tests/look.gd -- <folder> view,view...
extends SceneTree
var g; var dir := ""
func _init(): run()
func snap(n: String):
	await process_frame; await process_frame; await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir + "/" + n + ".png"); print(n, " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " triangles ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
func wait(n: int): for i in n: await process_frame
func ride(type: String):
	for o in g.parked: if o.type == type and not g.campus.inside(o.p.x, o.p.y):
		var p: Vector2 = o.p + Vector2(0, o.hw + .8).rotated(o.a); if g.campus.inside(p.x, p.y): continue
		g.go(p.x, p.y, o.a); await wait(3); if g.reach() == o: return o
func run():
	var a := OS.get_cmdline_user_args(); dir = a[0]; DirAccess.remove_absolute("user://settings.cfg"); var t := Time.get_ticks_msec(); await process_frame; change_scene_to_file("res://main.tscn"); await process_frame; await process_frame; g = current_scene
	while g.hud.stage == 0: await process_frame
	print("load ms ", Time.get_ticks_msec() - t); g.auto = false
	for q in a[1].split(","):
		var v := q.split("@"); if v.size() > 1: g.set_time(int(v[1]))
		if v[0] == "start": await wait(5); await snap("start"); continue
		if g.hud.stage == 1: g.hud.play()
		g.hud.tip = 9. if v[0] != "gate" else 0.; g.set_level(int(OS.get_environment("LEVEL")) if OS.has_environment("LEVEL") else 4)
		if v[0].begins_with("l:"): var p := v[0].substr(2).split(":"); if g.mode == 2: g.set_mode(0)
		match v[0]:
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
		if v[0].begins_with("xy"): var p := v[0].substr(2).split(":"); g.go(float(p[0]), float(p[1]), float(p[2]))
		await wait(7); await snap(q.replace(":", "_").replace("@", "-"))
	quit()
