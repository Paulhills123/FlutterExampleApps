# The lock of the trial copy: opens, counts, locks, takes only the right code. godot --path android -s res://tests/trial.gd  (add a file name ending for pictures)
extends SceneTree
var bad := 0
func check(n: String, ok: bool, more = ""): print("ok   " if ok else "FAIL ", n, "  ", more); if not ok: bad += 1
func _init(): run()
func wait(n: int): for i in n: await process_frame
func run():
	DirAccess.remove_absolute("user://pass.dat"); await process_frame; Trial.test = true; change_scene_to_file("res://main.tscn"); await process_frame; await process_frame; var g = current_scene; while g.hud.stage == 0: await process_frame
	var t: Trial = g.hud.trial; var out := OS.get_cmdline_user_args(); check("opens at first", not t.visible and not t.key.is_empty(), t.left.text); check("twelve hours", absf(t.until - t.seen - 43200.) < 100. and "12 hours" in t.left.text); if out: await wait(4); root.get_texture().get_image().save_png(out[0] + "_start.png")
	g.hud.play(); await wait(5); check("plays", not g.hud.busy()); g.study.naira = 7777; var was := t.seen; t.seen += 3600. * 9.; t.look(); check("still open after nine hours", not t.visible, t.left.text); t.keep()
	var twin := Trial.new(g.hud); check("remembered, and a clock turned back does not help", twin.seen >= was + 3600. * 8.99 and not twin.visible, twin.rest()); twin.left.queue_free(); twin.free()
	t.seen += 3600. * 3.1; t.look(); await wait(4); check("locks after twelve hours", t.visible and g.hud.busy(), t.number.text); g.hud.back(); check("back button does not open it", t.visible); if out: root.get_texture().get_image().save_png(out[0] + "_lock.png")
	t.keep(); twin = Trial.new(g.hud); check("still locked after closing", twin.visible and twin.phone() == t.phone()); twin.left.queue_free(); twin.free()
	t.typed.text = "ABCDEFGH"; t.open(); check("wrong code refused", t.visible, t.note.text); var no := t.phone().replace("-", ""); var code := Trial.letters(t.key, no, 7); print("SAMPLE ", no, " ", code)
	t.typed.text = Trial.letters(t.key, "12345678", 7); t.open(); check("another phone's code refused", t.visible); t.typed.text = code.left(4).to_lower() + "-" + code.right(4); t.open(); check("right code opens", not t.visible, t.rest()); check("seven days", absf(t.until - t.seen - 604800.) < 5.); check("money kept", g.study.naira == 7777)
	t.seen += 86400. * 8.; t.look(); check("locks again", t.visible and t.phone().replace("-", "") != no); t.typed.text = code; t.open(); check("a code works once", t.visible); t.typed.text = Trial.letters(t.key, t.phone().replace("-", ""), 0); t.open(); t.seen += 86400. * 900.; t.look(); check("for ever", not t.visible and not t.left.visible); print("problems: ", bad); quit(bad)
