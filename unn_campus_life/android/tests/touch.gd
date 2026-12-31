# Plays with simulated fingers, the way a phone does: start, walk with the stick while turning, run, jump, menu, drive, get out, back button.
extends SceneTree
var g; var bad := 0
func _init(): run()
func finger(i: int, p: Vector2, down: bool): var e := InputEventScreenTouch.new(); e.index = i; e.position = root.get_final_transform() * p; e.pressed = down; Input.parse_input_event(e)
func drag(i: int, p: Vector2, r: Vector2): var e := InputEventScreenDrag.new(); e.index = i; e.position = root.get_final_transform() * p; e.relative = r; Input.parse_input_event(e)
func wait(n: int): for i in n: await process_frame
func tap(p: Vector2): finger(3, p, true); await wait(2); finger(3, p, false); await wait(2)
func check(n: String, ok: bool): print("ok   " if ok else "FAIL ", n); if not ok: bad += 1
func run():
	await process_frame; change_scene_to_file("res://main.tscn"); await process_frame; await process_frame; g = current_scene; while g.hud.stage == 0: await process_frame
	g.weather.choose_kind(OS.get_environment("SKY") if OS.has_environment("SKY") else "Sunny"); g.set_time(1)
	var h = g.hud; var b: Button = h.start.get_node("v/go"); g.auto = false; g.set_level(0); await wait(3); await tap(b.get_global_rect().get_center()); check("start button", h.stage == 2)
	var p: Vector2 = g.pos; var y: float = g.yaw; finger(0, h.stick_at, true); drag(0, h.stick_at + Vector2(0, -70), Vector2(0, -70)); finger(1, Vector2(700, 300), true); await wait(5)
	for i in 10: drag(1, Vector2(700 + i * 10, 300), Vector2(10, 0)); await wait(1)
	check("two thumbs: walk %.1f m and turn %.2f" % [g.pos.distance_to(p), g.yaw - y], g.pos.distance_to(p) > .5 and absf(g.yaw - y) > .3)
	await tap(h.pads.run[0]); check("run while walking", h.run); finger(3, h.pads.jump[0], true); await wait(3); check("jump", g.air or g.vz > 0); finger(3, h.pads.jump[0], false); finger(0, h.stick_at, false); finger(1, Vector2(800, 300), false); await wait(45); check("stops (speed %.2f, stick %s, air %s)" % [g.vel.length(), h.stick, g.air], g.vel.length() < .5 and h.stick == Vector2.ZERO)
	await tap(h.pads.crouch[0]); check("crouch", g.moves.duck); await tap(h.pads.crouch[0]); check("and up again", not g.moves.duck); await tap(h.pads.moves[0]); await wait(2); var names: Array = h.pads.keys(); var area := root.get_visible_rect().size; var clash := []
	for a in names: for q in names: if a < q and h.pads[a][0].distance_to(h.pads[q][0]) < h.pads[a][1] + h.pads[q][1]: clash.append(a + "/" + q)
	for a in names: if h.pads[a][0].x > h.size.x - h.pads[a][1] or h.pads[a][0].y > h.size.y - h.pads[a][1] or h.pads[a][0].y < h.pads[a][1] or h.pads[a][0].x < h.pads[a][1]: clash.append(a + " off screen")
	check("list of moves opens, %d buttons, none on top of another %s" % [names.size(), clash], h.picking and clash.is_empty()); await tap(h.pads["m:dance"][0]); await wait(4); check("dances", g.moves.rest == "dance" and not h.picking); await tap(h.pads.use[0]); await wait(4); check("stops dancing", g.moves.rest == "")
	for k in [[KEY_W, "walks with the keyboard"]]: # keys as on a computer
		var e := InputEventKey.new(); e.physical_keycode = k[0]; e.pressed = true; Input.parse_input_event(e); var from: Vector2 = g.pos; await wait(25); check(k[1], g.pos.distance_to(from) > .8); e = InputEventKey.new(); e.physical_keycode = k[0]; Input.parse_input_event(e); await wait(20); check("and stops", g.vel.length() < .5)
	var ck := InputEventKey.new(); ck.physical_keycode = KEY_C; ck.pressed = true; Input.parse_input_event(ck); await wait(3); check("C crouches", g.moves.duck); g.moves.crouch()
	await tap(h.pads.menu[0]); check("menu opens", h.menu.visible); await wait(3); var pl: Control = h.menu.get_meta("places"); await tap(pl.get_child(5).get_global_rect().get_center()); check("place button: " + h.place_name, not h.menu.visible and g.pos.distance_to(p) > 100.)
	await tap(h.pads.menu[0]); await wait(3); var pt: Button; for q in h.menu.find_children("*", "Button", true, false): if q.text == "Play together": pt = q
	await tap(pt.get_global_rect().get_center()); await wait(2); check("play together opens", h.page.visible and not h.menu.visible); await tap(h.page.shirts.get_child(4).get_global_rect().get_center()); check("shirt chosen", g.cfg.get_value("net", "look", [0, 0])[1] == 4); await tap(h.page.box.get_child(0).get_child(1).get_global_rect().get_center()); check("and closes", not h.busy())
	g.net.state = "on"; await wait(2); await tap(h.pads.say[0]); await wait(2); var no := []
	for a in h.pads: for q in h.pads: if a < q and h.pads[a][0].distance_to(h.pads[q][0]) < h.pads[a][1] + h.pads[q][1]: no.append(a + "/" + q)
	check("phrases open, none on top of another %s" % [no], h.saying and no.is_empty() and h.pads.has("s:7")); h.saying = false; g.net.state = "off"; await wait(2)
	var only: PackedStringArray = OS.get_cmdline_user_args()
	if not "main" in only: await life_of_study(g, h)
	if "study" in only: print("problems: ", bad); quit(bad); return
	h.back(); check("phone back button opens menu", h.menu.visible); h.back(); check("and closes it", not h.menu.visible)
	for o in g.parked: if o.type == "sedan": g.go(o.p.x - sin(o.a) * 1.6, o.p.y + cos(o.a) * 1.6, o.a); await wait(3); if g.reach() == o: break
	check("Drive button shows", h.pads.has("use")); await tap(h.pads.use[0]); for i in 260: if g.drive == null: await wait(1)
	check("in the car", g.drive != null); await wait(3); p = g.pos; finger(2, h.pads.gas[0], true); await wait(40); check("drives %.1f m, %.0f km/h" % [g.pos.distance_to(p), g.drive.v * 3.6], g.pos.distance_to(p) > 1.); finger(2, h.pads.gas[0], false); await wait(3); check("gas released", not h.gas)
	await tap(h.pads.use[0]); for i in 260: if g.drive or not g.doors.on.is_empty(): await wait(1)
	check("gets out", g.drive == null and not g.campus.inside(g.pos.x, g.pos.y)); var seen := []
	var home = null; for hb in g.campus.d.buildings: if hb.n == "Nkrumah": home = hb
	var door: Array = Rooms.doors_of(home)[1]; var o2 := Vector2(door[1].y, -door[1].x); g.go(door[0].x + o2.x * 1.4, door[0].y + o2.y * 1.4, (-o2).angle()); await wait(20)
	check("Enter button shows", h.pads.has("use") and h.pads.use[2] == "Enter"); await tap(h.pads.use[0]); for i in 90: if g.indoors == null or g.passing: await wait(1)
	check("inside the hostel", g.indoors != null and g.campus.room != null); var ip: Vector2 = g.pos; h.stick = Vector2(0, 1); await wait(30); h.let_go(); check("walks inside", g.pos.distance_to(ip) > .5); g.pos = g.indoors.to(0., 1.2); await wait(20)
	check("Go out button shows", h.pads.has("use") and h.pads.use[2] == "Go out"); await tap(h.pads.use[0]); for i in 60: if g.indoors or g.passing: await wait(1)
	check("outside again", g.indoors == null and not g.campus.inside(g.pos.x, g.pos.y)); await wait(5)
	for i in 3: await tap(h.pads.view[0]); seen.append(g.mode)
	check("view button %s" % [seen], seen == [1, 2, 0]); print("problems: ", bad); quit()
func life_of_study(g, h): # tasks, map, food, football
	await tap(h.pads.tasks[0]); await wait(3); check("tasks open", h.desk.visible and h.busy()); var sb: Button; for q in h.desk.box.find_children("*", "Button", true, false): if q.text == "Start" and sb == null: sb = q
	await tap(sb.get_global_rect().get_center()); await wait(8); check("a task starts and shows the way", not h.desk.visible and not g.study.now.is_empty() and g.study.way.size() > 1); await tap(h.mini.position + h.mini.size / 2.); await wait(3); check("small map opens the large one", h.desk.visible and h.desk.chart.visible)
	await tap(h.desk.chart.global_position + h.desk.chart.at(Vector2(124, -112))); check("a tap chooses a place: " + str(g.study.goal.get("name", "")), g.study.goal.get("name", "") == "Library"); await tap(h.desk.shut_b.get_global_rect().get_center()); check("and back to the campus", not h.desk.visible)
	g.study.stop(); g.study.goal = {}; var st = g.campus.d.stalls[0]; g.go(st[0] + 1.5, st[1] + 1.5); await wait(40); check("food button at a stall", h.pads.has("act")); var over := []
	for a in h.pads: for q in h.pads: if a < q and h.pads[a][0].distance_to(h.pads[q][0]) < h.pads[a][1] + h.pads[q][1]: over.append(a + "/" + q)
	check("buttons apart %s" % [over], over.is_empty()); var bb: Button; await tap(h.pads.act[0]); await wait(3); for q in h.desk.box.find_children("*", "Button", true, false): if q.text == "Buy" and bb == null: bb = q
	var purse: int = g.study.naira; await tap(bb.get_global_rect().get_center()); await wait(2); check("buys food", g.study.naira < purse and not h.desk.visible)
	var F: Football = g.ballgame; g.go(F.C.x, F.C.y - 20., PI / 2.); await wait(24); check("football offered", h.pads.has("act") and h.pads.act[2] == "Play football"); await tap(h.pads.act[0]); await wait(3); var play: Button; for q in h.desk.box.find_children("*", "Button", true, false): if q.text == "Play" and play == null: play = q
	await tap(play.get_global_rect().get_center()); await wait(8); check("a match begins", F.mode == "match" and F.men.size() == 13); over = []
	for a in h.pads: for q in h.pads: if a < q and h.pads[a][0].distance_to(h.pads[q][0]) < h.pads[a][1] + h.pads[q][1]: over.append(a + "/" + q)
	check("football buttons apart %s" % [over], over.is_empty()); F.owner_ = F.me; F.state = "play"; finger(3, h.pads.kick[0], true); await wait(6); check("holding Shoot gathers power", F.hold > 0.)
	finger(3, h.pads.kick[0], false); await wait(2); check("letting go shoots", F.hold < 0. and F.v.length() > 5.); await tap(h.pads.quit[0]); await wait(3); check("leave asks first", h.desk.visible and F.on()); F.stop(""); h.desk.shut()
