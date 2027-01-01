# Pictures of playing together, with pretend friends: godot --path android -s res://tests/friends.gd -- <folder>
extends SceneTree
var g
func _init(): run()
func state(f: Array, t: float) -> PackedByteArray:
	var b := PackedByteArray(); b.resize(18); b.encode_u16(0, f[0]); var p: Vector2 = f[4] + Vector2.from_angle(f[5]) * f[6] * t; b.encode_float(2, p.x); b.encode_float(6, p.y); b.encode_s16(10, roundi(g.campus.floor_at(p.x, p.y) * 50.)); b.encode_u16(12, int(fposmod(f[5], TAU) / TAU * 65535.)); b.encode_s8(14, roundi(f[6] * 5.)); b[15] = f[7]; b.encode_u16(16, f[8]); return b
func snap(n: String): await process_frame; await process_frame; root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + n + ".png")
func run():
	await process_frame; change_scene_to_file("res://main.tscn"); await process_frame; await process_frame; g = current_scene; while g.hud.stage == 0: await process_frame
	await snap("0start"); g.auto = false; g.set_level(3); g.weather.choose_kind("Sunny"); g.weather.choose_hour(11.); g.hud.play(); g.go(233.5, 239.5, 1.36); var net: Net = g.net; var c := Vector2.from_angle(1.36); var s := Vector2(c.y, -c.x); var o: Vector2 = g.pos
	var bus := 1; for i in g.parked.size(): if g.parked[i].type == "keke": bus = i + 1; break
	var l := [[1, "Ada", 3, 5, o + c * 5. + s * -1.6, 4.4, 0., 17, 0], [2, "Emeka", 0, 2, o + c * 5. + s * .4, 4.6, 0., 18, 0], [3, "Ngozi", 4, 11, o + c * 6. + s * 2.6, 4.2, 0., 9, 0], [4, "Tunde", 1, 4, o + c * 9. + s * -7., 0., 5.4, 11, 0], [5, "Bola", 2, 1, o + c * 4. + s * -4., 4.7, 0., 12, 0], [6, "Chidi", 1, 9, o + c * 10. + s * -9., 0., 4., 10, bus], [7, "Uche", 0, 0, o + c * 7. + s * 5.4, 3.6, .8, 13, 0]]
	net.state = "on"; for f in l: net.meet([f[0], f[1], f[2], f[3]])
	var t := 0.
	for i in 90:
		if i % 4 == 0:
			var b := PackedByteArray([1]); for f in l: b.append_array(state(f, t))
			net.places(b)
		if i == 60: net.list[0].word = "How far?"; net.list[0].word_t = 5.; net.my_word = "Hello!"; net.my_word_t = 5.
		t += 1. / 30.; await process_frame
	await snap("1friends"); g.hud.saying = true; await snap("2say"); g.hud.saying = false; print("draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	g.hud.page.open(); await snap("3list"); net.ws = null; net.leave(); net.games = {"192.168.43.1": {name = "Paul", n = 3, t = 1e9}}; g.hud.page.show_all(); await snap("4page"); g.hud.page.get_child(1).scroll_vertical = 9999; await snap("5page"); quit()
