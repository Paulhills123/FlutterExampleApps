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
	var h = g.hud; var b: Button = h.start.get_node("v/go"); g.auto = false; g.set_level(0); await wait(3); await tap(b.get_global_rect().get_center()); check("start button", h.stage == 2)
	var p: Vector2 = g.pos; var y: float = g.yaw; finger(0, h.stick_at, true); drag(0, h.stick_at + Vector2(0, -70), Vector2(0, -70)); finger(1, Vector2(700, 300), true); await wait(5)
	for i in 10: drag(1, Vector2(700 + i * 10, 300), Vector2(10, 0)); await wait(1)
	check("two thumbs: walk %.1f m and turn %.2f" % [g.pos.distance_to(p), g.yaw - y], g.pos.distance_to(p) > .5 and absf(g.yaw - y) > .3)
	await tap(h.pads.run[0]); check("run while walking", h.run); finger(3, h.pads.jump[0], true); await wait(3); check("jump", g.air or g.vz > 0); finger(3, h.pads.jump[0], false); finger(0, h.stick_at, false); finger(1, Vector2(800, 300), false); await wait(45); check("stops (speed %.2f, stick %s, air %s)" % [g.vel.length(), h.stick, g.air], g.vel.length() < .5 and h.stick == Vector2.ZERO)
	await tap(h.pads.menu[0]); check("menu opens", h.menu.visible); await wait(3); var pl: Control = h.menu.get_meta("places"); await tap(pl.get_child(5).get_global_rect().get_center()); check("place button: " + h.place_name, not h.menu.visible and g.pos.distance_to(p) > 100.)
	h.back(); check("phone back button opens menu", h.menu.visible); h.back(); check("and closes it", not h.menu.visible)
	for o in g.parked: if o.type == "sedan": g.go(o.p.x - sin(o.a) * 1.6, o.p.y + cos(o.a) * 1.6, o.a); await wait(3); if g.reach() == o: break
	check("Drive button shows", h.pads.has("use")); await tap(h.pads.use[0]); check("in the car", g.drive != null); await wait(3); p = g.pos; finger(2, h.pads.gas[0], true); await wait(40); check("drives %.1f m, %.0f km/h" % [g.pos.distance_to(p), g.drive.v * 3.6], g.pos.distance_to(p) > 1.); finger(2, h.pads.gas[0], false); await wait(3); check("gas released", not h.gas)
	await tap(h.pads.use[0]); check("gets out", g.drive == null and not g.campus.inside(g.pos.x, g.pos.y)); var seen := []
	for i in 3: await tap(h.pads.view[0]); seen.append(g.mode)
	check("view button %s" % [seen], seen == [1, 2, 0]); print("problems: ", bad); quit()
