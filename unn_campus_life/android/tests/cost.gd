# Times each part of the game's own code, average and worst, in microseconds. A budget phone is roughly 6 to 10 times slower than this computer.
extends SceneTree
var g
func _init(): run()
func t(n: String, f: Callable, c := 60):
	var worst := 0; var sum := 0
	for i in c: var a := Time.get_ticks_usec(); f.call(); a = Time.get_ticks_usec() - a; sum += a; worst = maxi(worst, a)
	print(n, ": average ", sum / c, " worst ", worst)
func run():
	await process_frame; change_scene_to_file("res://main.tscn"); await process_frame; await process_frame; g = current_scene
	while g.hud.stage == 0: await process_frame
	g.weather.choose_kind(OS.get_environment("SKY") if OS.has_environment("SKY") else "Sunny"); g.set_time(1)
	g.hud.play(); g.set_process(false); g.set_level(5); g.go(-1100, 160); g.hud.stick = Vector2(0, 1); g.hud.run = true
	t("walk", func(): g.step(.033)); t("camera", func(): g.aim(.033, true)); t("body", func(): g.man.animate(.033, 4., false, 0.)); t("grass square", func(): g.pos += Vector2(3, 0); g.grass()); t("place name", func(): g.hud.where()); t("buttons", func(): g.hud.layout())
	t("find vehicle", func(): g.around_at = Vector2(1e9, 0); g.reach()); g.set_time(3); t("lamps", func(): g.lamp_at = Vector2(1e9, 0); g.lamps()); t("quality change", func(): g.set_level(3 + randi() % 2), 6); g.go(-1100, 160); for i in 60: g.traffic.step(.033); g.people.step(.033)
	t("people", func(): g.people.step(.033), 200); t("traffic", func(): g.traffic.step(.033), 200); t("animals", func(): g.beasts.step(.033), 200); t("birds and dust", func(): g.life.step(.033), 200); t("new place, people", func(): g.go(randf_range(-600, 900), randf_range(-400, 400)); g.people.step(.033), 20); t("new place, traffic", func(): g.go(randf_range(-600, 900), randf_range(-400, 400)); g.traffic.step(.033), 20)
	t("near a wall", func(): g.moves.ahead(Vector2(1, 0)); g.moves.near_bench())
	t("get in", func(): g.board(g.parked[randi() % 40], true); g.leave(), 10); quit()
