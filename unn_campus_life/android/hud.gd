class_name Hud extends Control
# Everything on the glass: loading and start screen, thumb stick, buttons, round map, menu. Several fingers work at once.
const GREEN := Color(.09, .22, .17); const CREAM := Color(.984, .945, .855); const EARTH := Color(.66, .28, .165); const GOLD := Color(1., .784, .27)
const NAMES := {"sedan": "car", "suv": "jeep", "bus": "bus", "keke": "keke", "bike": "bicycle"}
var game: Node
var stage := 0 # 0 loading, 1 start screen, 2 playing
var stick := Vector2.ZERO; var run := false; var jump := false; var sink := false; var gas := false; var brake := false; var fps := 0.
var font: Font; var bold: Font
var stick_at := Vector2.ZERO; var stick_id := -1; var look_id := -1; var held := {} # finger -> button name
var pads := {} # button name -> [middle, radius, label]
var clock := 0.; var place_name := ""; var note := ""; var mini: TextureRect; var menu: Control; var start: Control; var bar := 0.; var quality: Label; var sky_now: Label; var big: Control; var tip := 9.; var bench_by := false; var picking := false; var saying := false; var dark := 0.; var said := ""; var said_t := 0.; var house_by = null; var page: Page # picking: the list of moves is open. saying: the list of phrases. page: playing together
var desk: Desk; var trial: Trial; var jump_there := true; var keyed := false; var down := {} # keys and gamepad buttons being held

func _ready():
	font = load("res://fonts/overpass-latin-700-normal.woff2"); font.fallbacks = [load("res://fonts/overpass-latin-ext-700-normal.woff2")];  bold = load("res://fonts/overpass-latin-900-normal.woff2"); set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	var th := Theme.new(); th.default_font = font; th.default_font_size = 24
	for q in [["normal", Color(.17, .37, .29)], ["hover", Color(.17, .37, .29)], ["pressed", EARTH], ["focus", Color(0, 0, 0, 0)]]: var b := StyleBoxFlat.new(); b.bg_color = q[1]; b.set_corner_radius_all(12); b.content_margin_left = 18; b.content_margin_right = 18; b.content_margin_top = 12; b.content_margin_bottom = 9; th.set_stylebox(q[0], "Button", b)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: th.set_color(c, "Button", CREAM)
	th.set_color("font_color", "Label", CREAM); theme = th
	mini = TextureRect.new(); mini.texture = load("res://art/map.jpg"); mini.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; mini.size = Vector2(168, 168); mini.mouse_filter = MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/mini.gdshader"); mini.material = m; mini.show_behind_parent = true; mini.visible = false; add_child(mini)
	make_start(); make_menu(); page = Page.new(self); add_child(page); desk = Desk.new(self); add_child(desk); if Trial.on(): trial = Trial.new(self); add_child(trial)
	get_viewport().size_changed.connect(layout); layout()

func text(s: String, size_px: int, f: Font = null) -> Label:
	var l := Label.new(); l.text = s; l.add_theme_font_size_override("font_size", size_px); if f: l.add_theme_font_override("font", f)
	return l
func button(s: String, f: Callable) -> Button:
	var b := Button.new(); b.text = s; b.focus_mode = FOCUS_NONE; b.pressed.connect(f); return b
func shade(c: Color) -> ColorRect:
	var r := ColorRect.new(); r.color = c; r.set_anchors_and_offsets_preset(PRESET_FULL_RECT); return r

func make_start():
	start = Control.new(); start.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(start); var s := shade(GREEN); s.name = "shade"; start.add_child(s)
	var v := VBoxContainer.new(); v.name = "v"; v.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE); v.offset_left = 70; v.offset_right = 690; v.offset_top = 60; v.offset_bottom = -30; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 16); start.add_child(v)
	v.add_child(text("UNN Campus Life", 68, bold)); var t := text("Left thumb moves, right thumb looks around. Push the stick a little to walk, fully to jog. Jump also takes you over hedges and low walls. Tap Moves to sit, wave, phone or dance. Stand beside a parked car, bus, keke or bicycle and tap Drive or Ride." if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios") else "W A S D to move, Shift to run, Space to jump or climb, C to crouch or roll, E to drive or sit, G for moves, V for the view. Hold the mouse button to look around. F11 for full screen. A gamepad works too.", 23); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(t)
	var b := button("Loading the campus...", play); b.name = "go"; b.disabled = true; b.add_theme_font_size_override("font_size", 30); var sb := StyleBoxFlat.new(); sb.bg_color = EARTH; sb.set_corner_radius_all(14); sb.content_margin_top = 16; sb.content_margin_bottom = 12; b.add_theme_stylebox_override("normal", sb); b.add_theme_stylebox_override("hover", sb); b.add_theme_stylebox_override("disabled", sb); b.add_theme_color_override("font_disabled_color", CREAM); v.add_child(b); var o := button("Play together", func(): page.open()); o.name = "online"; o.visible = false; v.add_child(o)
	var c := text("Map data © OpenStreetMap contributors (ODbL). Some features traced from Esri World Imagery. A student project, not an official University of Nigeria product. Full credits are in the menu.", 16); c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.modulate.a = .85; v.add_child(c)
func busy() -> bool: return menu.visible or page.visible or desk.visible or (trial != null and trial.visible)
func loading(f: float): bar = f; queue_redraw(); start.get_node("v/go").text = "Loading the campus... %d%%" % int(f * 100)
func ready_to_play(): stage = 1; bar = 1.; queue_redraw(); var b: Button = start.get_node("v/go"); b.disabled = false; b.text = "Start"; start.get_node("v/online").visible = true; start.get_node("shade").color = Color(GREEN, .62); game.apply_reach()
func say_now(s: String, secs := 2.5): said = s; said_t = secs
func play(): stage = 2; game.playing = true; start.visible = false; mini.visible = true; game.apply_reach(); game.ambience(); game.cam_d = 4.3; clock = 9.; tip = 0.; game.hold = 4.; game.free_spot(); layout()

func make_menu():
	menu = Control.new(); menu.set_anchors_and_offsets_preset(PRESET_FULL_RECT); menu.visible = false; add_child(menu); menu.add_child(shade(Color(GREEN, .93)))
	var sc := ScrollContainer.new(); sc.set_anchors_and_offsets_preset(PRESET_FULL_RECT); sc.offset_left = 60; sc.offset_right = -60; sc.offset_top = 24; sc.offset_bottom = -20; menu.add_child(sc); var v := VBoxContainer.new(); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 12); sc.add_child(v)
	var top := HBoxContainer.new(); v.add_child(top); var h := text("Menu", 44, bold); h.size_flags_horizontal = SIZE_EXPAND_FILL; top.add_child(h); top.add_child(button("Tasks", func(): menu.visible = false; desk.show_tasks())); top.add_child(button("Map", func(): menu.visible = false; desk.show_map())); top.add_child(button("Play together", func(): menu.visible = false; page.open())); top.add_child(button("Back to campus", close_menu))
	if OS.has_feature("pc"): top.add_child(button("Quit game", func(): game.save(); get_tree().quit()))
	v.add_child(text("Go to", 26)); var g := HFlowContainer.new(); g.name = "places"; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); v.add_child(g); menu.set_meta("places", g)
	sky_now = text("Time and weather", 26); v.add_child(sky_now); var tm := HFlowContainer.new(); tm.add_theme_constant_override("h_separation", 10); v.add_child(tm)
	tm.add_child(button("Nsukka time now", func(): game.weather.choose_hour(-1.); close_menu())); for i in 4: tm.add_child(button(["Morning", "Noon", "Evening", "Night"][i], func(): game.set_time(i); close_menu()))
	var wm := HFlowContainer.new(); wm.add_theme_constant_override("h_separation", 10); wm.add_theme_constant_override("v_separation", 10); v.add_child(wm); wm.add_child(button("Nsukka weather now", func(): game.weather.choose_kind(""); close_menu()))
	for k in Weather.KINDS: wm.add_child(button(k, func(): game.weather.choose_kind(k); close_menu()))
	quality = text("Graphics", 26); v.add_child(quality); var q := HFlowContainer.new(); q.add_theme_constant_override("h_separation", 10); v.add_child(q)
	for e in [["Automatic", -1], ["Smoothest", 1], ["Balanced", 3], ["Best looking", 5]]: q.add_child(button(e[0], func(): game.auto = e[1] < 0; game.set_level(3 if e[1] < 0 else e[1]); game.good = 0; show_quality()))
	var c := text("Buildings and roads © OpenStreetMap contributors (ODbL). Extra buildings, trees and boundary traced from Esri World Imagery. A few small buildings from Google Open Buildings (CC BY 4.0) through Overture Maps. Main Gate, library, Arts, Pharmacy, General Studies, administration, African Studies, Christ Church Chapel and the Saint Peter statue follow public photos (Wikimedia Commons); Balewa, Mary Slessor and Akintola hostels follow photos on studentship.com.ng. Most other walls, heights and gates are estimates, and so are street lights, poles, tanks, signboards, stalls, crossings, hedges, the flag, vehicles, traffic and people. Nobody in the game is a real person. Body model from MakeHuman data (CC0). Movement data from mocap.cs.cmu.edu; the database was created with funding from NSF EIA-0196217. Live weather by Open-Meteo.com (CC BY 4.0), with dust from CAMS; it is worked out by computer models, so it can differ from what you see outside. Room surfaces, chairs, sofa and plant from Poly Haven (CC0). What is inside every building is a guess. Made with Godot Engine (MIT licence, godotengine.org/license). Overpass font (OFL). A student project, not an official University of Nigeria product.", 17); c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.modulate.a = .85; v.add_child(c)
func show_quality(): quality.text = "Graphics: %s   (now level %d of 6, %d pictures a second)" % ["automatic" if game.auto else "chosen by you", game.level + 1, roundi(fps)]
func open_menu():
	let_go(); show_quality(); sky_now.text = "Time and weather: " + game.weather.report(); var g: Control = menu.get_meta("places")
	if g.get_child_count() == 0: for p in game.campus.d.places: g.add_child(button(p[0], travel.bind(p)))
	menu.visible = true; game.sound.engine.stop(); queue_redraw()
func travel(p: Array):
	game.ballgame.stop(""); if not game.study.now.is_empty(): close_menu(); game.study.goal = {}; say_now("Finish or give up your task first,\nor use Map to see the way"); return
	if game.mode == 2: game.set_mode(0)
	game.go(p[1], p[2], p[3]); close_menu()
func close_menu(): menu.visible = false; clock = 9.; game.hold = 3.; game.save(); queue_redraw()
func back():
	if trial and trial.visible: return
	if desk.visible: desk.shut(); return
	if page.visible: page.shut(); return
	if stage != 2: return
	if menu.visible: close_menu()
	else: open_menu()

func safe() -> Rect2: # keeps clear of camera holes and rounded corners
	var s := get_viewport_rect().size; var w := Vector2(DisplayServer.window_get_size()); var r := Rect2(DisplayServer.get_display_safe_area()); if w.x < 1. or not OS.has_feature("mobile"): return Rect2(Vector2.ZERO, s)
	var k := s / w; var a := r.position * k; var b := (w - r.end).max(Vector2.ZERO) * k; return Rect2(a, s - a - b)
func layout():
	if not mini: return
	var r := safe(); mini.position = Vector2(r.end.x - 186, r.position.y + 16); stick_at = Vector2(r.position.x + 165, r.end.y - 160); queue_redraw()
	pads.clear(); if stage != 2: return
	var e := r.end; var o = game.reach(); pads["menu"] = [Vector2(r.position.x + 52, r.position.y + 50), 32., ""]; pads["tasks"] = [Vector2(r.position.x + 52, r.position.y + 140), 38., "Tasks"]; pads["view"] = [Vector2(e.x - 232, r.position.y + 58), 38., ["Eye", "Drone", "Back"][game.mode]]
	if game.mode == 2: pads["run"] = [Vector2(e.x - 90, e.y - 210), 52., "Fast"]; pads["jump"] = [Vector2(e.x - 215, e.y - 90), 52., "Up"]; pads["sink"] = [Vector2(e.x - 90, e.y - 80), 52., "Down"]
	elif game.drive: pads["gas"] = [Vector2(e.x - 100, e.y - 118), 74., "Gas"]; pads["brake"] = [Vector2(e.x - 262, e.y - 90), 58., "Brake"]; pads["use"] = [Vector2(e.x - 90, e.y - 268), 48., "Get out"]
	elif game.ballgame.on():
		var B: Football = game.ballgame; pads["kick"] = [Vector2(e.x - 262, e.y - 96), 62., "Tackle" if B.owner_ and B.owner_ != B.me and B.owner_.team == 1 else "Shoot"]; pads["quit"] = [Vector2(e.x - 232, r.position.y + 58), 38., "Leave"]; pads.erase("view")
		if B.mode == "match": pads["run"] = [Vector2(e.x - 100, e.y - 112), 66., "Run"]; pads["pass"] = [Vector2(e.x - 118, e.y - 266), 54., "Call" if B.owner_ and B.owner_ != B.me and B.owner_.team == 0 else "Pass"]
	else:
		if game.ballgame.near and game.ballgame.here() and game.ballgame.reach(): pads["kick"] = [Vector2(e.x - 228, e.y - 222), 62., "Kick"]
		pads["run"] = [Vector2(e.x - 100, e.y - 112), 66., "Run"]; pads["jump"] = [Vector2(e.x - 245, e.y - 86), 52., "Jump"]; pads["crouch"] = [Vector2(e.x - 366, e.y - 66), 46., "Roll" if game.vel.length() > 2.2 else "Crouch"]; pads["moves"] = [Vector2(e.x - 88, e.y - 256), 46., "Moves"]
		var do: Array = game.study.offer() if not picking and not saying else []; if do: pads["act"] = [Vector2(e.x - 228, e.y - 354), 60., do[0]]
		if game.net.on(): pads["say"] = [Vector2(e.x - 88, e.y - 358), 38., "Say"]
		if saying: for i in Net.SAY.size(): pads["s:%d" % i] = [Vector2(e.x - 560 + (i % 4) * 118, e.y - 460 + (i / 4) * 112), 50., Net.SAY[i]]
		if game.moves.rest != "": pads["use"] = [Vector2(e.x - 228, e.y - 222), 62., "Get up" if game.moves.rest in ["bench", "ground"] else "Stop"]
		elif o: pads["use"] = [Vector2(e.x - 228, e.y - 222), 62., "Drive " + NAMES[o.type]]
		elif game.indoors and game.indoors.at_door(): pads["use"] = [Vector2(e.x - 228, e.y - 222), 62., "Go out"]
		elif pads.has("kick"): pass
		elif bench_by: pads["use"] = [Vector2(e.x - 228, e.y - 222), 62., "Sit down"]
		elif house_by: pads["use"] = [Vector2(e.x - 228, e.y - 222), 62., "Enter"]
		if picking: for i in Moves.LIST.size(): pads["m:" + Moves.LIST[i][1]] = [Vector2(e.x - 560 + (i % 4) * 118, e.y - 460 + (i / 4) * 112), 50., Moves.LIST[i][0]]

func tick(dt: float):
	tip += dt; said_t -= dt; if not game.passing: dark = move_toward(dark, 0., dt * 2.5)
	keys(dt)
	clock += dt; var m: ShaderMaterial = mini.material; var c: Campus = game.campus; m.set_shader_parameter("centre", Vector2((game.pos.x - c.gx0) / 2884.7, (c.gy0 - game.pos.y) / 2240.4)); m.set_shader_parameter("span", Vector2(340. / 2884.7, 340. / 2240.4))
	if clock > .3: clock = 0.; where(); house_by = game.house(); bench_by = not game.drive and game.mode != 2 and game.moves.near_bench() >= 0
	layout()
func where(): # the name of the place, road or building
	var p: Vector2 = game.pos; var c: Dictionary = game.campus.d; var best := 1e9; var n := ""; var b = null; var bd := 18.; var look := Vector2.from_angle(game.yaw) * (6. if game.mode != 2 else 0.) # what lies ahead counts as nearer than what is behind
	for e in c.extra: var q := p.distance_to(Vector2(e[1], e[2])) - (70. if String(e[0])[0] == "A" else 15.); if q < best: best = q; n = e[0]
	for o in game.campus.buildings_near(p):
		var dx: float = o.x - p.x; var dy: float = o.y - p.y; if dx * dx + dy * dy > 22500.: continue
		if o.n != "": var q: float = sqrt(dx * dx + dy * dy) - sqrt(o.a) / 2. - look.dot(Vector2(dx, dy).normalized()); if q < best: best = q; n = o.n
		if dx * dx + dy * dy > 8100. or game.drive or game.mode == 2: continue
		var r: PackedFloat32Array = o.r; var s := r.size(); for i in range(0, s, 2): var e := Geometry2D.get_closest_point_to_segment(p, Vector2(r[i], r[i + 1]), Vector2(r[(i + 2) % s], r[(i + 3) % s])) - p; var q := e.length() - look.dot(e.normalized()); if q < bd: bd = q; b = o
	if b and b.n != "" and best > 0. and not c.extra.any(func(e): return e[0] == n): n = b.n; best = minf(best, bd) # the title and the small line name the same building
	var road := ""; for r in c.roads:
		if not r.box.has_point(p): continue
		var l: PackedFloat32Array = r.p; for i in range(0, l.size() - 2, 2): if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, Vector2(l[i], l[i + 1]), Vector2(l[i + 2], l[i + 3]))) < 81.: road = r.n
	place_name = n if best < 28. else road if road != "" else "Near " + n if best < 140. else "UNN campus"; note = ""
	if game.indoors: place_name = game.indoors.b.n.get_slice(" (", 0) if game.indoors.b.n != "" else Rooms.title(game.indoors.kind); note = game.indoors.note(); return
	if game.mode == 2: note = "Drone, %d m up" % roundi(game.high)
	elif b and not game.drive: note = "%s: %s, %d floor%s%s" % [b.id, "part-built rooms" if b.k == "unfinished" else b.k, b.lv, "s" if b.lv > 1 else "", " (from photo)" if b.known == 2 else "" if b.known else " (estimate)"]

func keys(dt: float): # keyboard and gamepad
	var k := Vector2(float(on([KEY_D, KEY_RIGHT])) - float(on([KEY_A, KEY_LEFT])), float(on([KEY_W, KEY_UP])) - float(on([KEY_S, KEY_DOWN]))); if k.length() > 1.: k = k.normalized()
	for j in Input.get_connected_joypads():
		var s := Vector2(Input.get_joy_axis(j, JOY_AXIS_LEFT_X), -Input.get_joy_axis(j, JOY_AXIS_LEFT_Y)); if s.length() > .2: k = s.limit_length(1.)
		var l := Vector2(Input.get_joy_axis(j, JOY_AXIS_RIGHT_X), Input.get_joy_axis(j, JOY_AXIS_RIGHT_Y)); if l.length() > .18: game.looked = 0.; game.yaw -= l.x * absf(l.x) * dt * 3.2; game.pitch = clampf(game.pitch + l.y * absf(l.y) * dt * 2., -.5, 1.25)
		for q in [["gas", JOY_AXIS_TRIGGER_RIGHT], ["brake", JOY_AXIS_TRIGGER_LEFT]]:
			if Input.get_joy_axis(j, q[1]) > .3: down[q[0]] = true
			else: down.erase(q[0])
	if stick_id < 0 and (k != Vector2.ZERO or keyed): stick = k; keyed = k != Vector2.ZERO; tip = maxf(tip, 99.)
	if game.drive: gas = down.has("gas") or (keyed and on([KEY_W, KEY_UP])) or held.values().has("gas"); brake = down.has("brake") or (keyed and on([KEY_S, KEY_DOWN])) or held.values().has("brake")
func on(l: Array) -> bool: return l.any(func(q): return Input.is_physical_key_pressed(q))
func press(k: String, now: bool): # one place for every key, gamepad button and pad
	if game.ballgame.on(): k = {"jump": "kick", "crouch": "pass", "moves": "pass", "act": "", "view": "", "use": ""}.get(k, k)
	if k in ["kick", "pass"]: game.ballgame.press(k, now); return
	match k:
		"jump", "sink":
			if now: down[k] = true
			else: down.erase(k)
			hold_all()
		"run": run = now if keyed or now else false
	if not now: return
	match k:
		"use": let_go(); game.use()
		"view": game.set_mode((game.mode + 1) % 3)
		"menu": back()
		"tasks": desk.show_tasks()
		"quit": desk.show_football()
		"map": desk.show_map()
		"act": game.study.act()
		"crouch": game.moves.crouch()
		"moves": picking = not picking; saying = false
		"say": saying = not saying; picking = false
		_:
			if k.begins_with("m:"): picking = false; game.moves.do(k.substr(2))
			if k.begins_with("s:"): saying = false; game.net.say(int(k.substr(2)))
const KEYS := {KEY_SPACE: "jump", KEY_C: "crouch", KEY_CTRL: "crouch", KEY_E: "use", KEY_F: "use", KEY_ENTER: "use", KEY_V: "view", KEY_M: "menu", KEY_ESCAPE: "menu", KEY_G: "moves", KEY_SHIFT: "run", KEY_X: "sink", KEY_TAB: "tasks", KEY_N: "map", KEY_Q: "act"}
const BUTTONS := {JOY_BUTTON_A: "jump", JOY_BUTTON_B: "crouch", JOY_BUTTON_X: "use", JOY_BUTTON_Y: "moves", JOY_BUTTON_BACK: "view", JOY_BUTTON_START: "menu", JOY_BUTTON_LEFT_SHOULDER: "run", JOY_BUTTON_LEFT_STICK: "run", JOY_BUTTON_RIGHT_SHOULDER: "sink", JOY_BUTTON_DPAD_UP: "tasks", JOY_BUTTON_DPAD_DOWN: "map", JOY_BUTTON_DPAD_RIGHT: "act"}
func let_go(): stick = Vector2.ZERO; stick_id = -1; look_id = -1; held.clear(); down.clear(); jump = false; sink = false; gas = false; brake = false; run = false; picking = false; saying = false; queue_redraw()
func hold_all():
	for k in ["jump", "sink", "gas", "brake"]: set(k, held.values().has(k) or down.has(k))

func _input(e: InputEvent):
	if trial and trial.visible: return
	if desk.visible:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode in [KEY_ESCAPE, KEY_TAB]: desk.shut(); get_viewport().set_input_as_handled()
			elif e.keycode in [KEY_SPACE, KEY_ENTER] and not desk.test.is_empty(): desk.stop_needle(); get_viewport().set_input_as_handled()
		elif e is InputEventJoypadButton and e.pressed:
			if e.button_index == JOY_BUTTON_B: desk.shut()
			elif e.button_index == JOY_BUTTON_A: desk.stop_needle()
		return
	if page.visible:
		if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: page.shut(); get_viewport().set_input_as_handled()
		return
	if (e is InputEventKey and not e.echo) or e is InputEventJoypadButton:
		var k: String = KEYS.get(e.physical_keycode, "") if e is InputEventKey else BUTTONS.get(e.button_index, "")
		if e is InputEventKey and e.pressed and e.keycode == KEY_F11: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN); return
		if stage == 1 and e.pressed and k in ["jump", "use"]: play(); return
		if e is InputEventKey and e.pressed and e.physical_keycode >= KEY_1 and e.physical_keycode < KEY_1 + Moves.LIST.size(): k = "m:" + Moves.LIST[e.physical_keycode - KEY_1][1]
		if stage == 2 and k != "" and (not menu.visible or k == "menu"): press(k, e.pressed)
		return
	if stage != 2 or menu.visible: return
	if e is InputEventMouse: # a real mouse works like one finger. Clicks the engine makes up from touches are left out.
		if e.device == InputEvent.DEVICE_ID_EMULATION: return
		if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			if e.button_index == MOUSE_BUTTON_RIGHT: look_id = 91 if e.pressed else -1; return
			var f := InputEventScreenTouch.new(); f.index = 90; f.position = e.position; f.pressed = e.pressed; e = f
		elif e is InputEventMouseMotion and e.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
			var f := InputEventScreenDrag.new(); f.index = 91 if look_id == 91 else 90; f.position = e.position; f.relative = e.relative; e = f
	if e is InputEventScreenTouch:
		if e.pressed:
			for k in pads:
				if e.position.distance_to(pads[k][0]) > pads[k][1] + 14.: continue
				held[e.index] = k; hold_all()
				match k:
					"run": run = not run
					"use": let_go(); held[e.index] = k; game.use()
					"jump", "sink", "gas", "brake": pass
					_: press(k, true)
				tip = maxf(tip, 6.); return
			picking = false; saying = false; if mini.visible and e.position.distance_to(mini.position + mini.size / 2.) < 84.: desk.show_map(); return
			if stick_id < 0 and e.position.x < get_viewport_rect().size.x * .42: stick_id = e.index; push_stick(e.position)
			elif look_id < 0: look_id = e.index
		else:
			if held.get(e.index, "") == "kick": press("kick", false)
			held.erase(e.index); hold_all()
			if e.index == stick_id:
				stick_id = -1; stick = Vector2.ZERO
				if not game.drive and game.mode != 2: run = false
			if e.index == look_id: look_id = -1
	elif e is InputEventScreenDrag:
		if e.index == stick_id: push_stick(e.position)
		elif e.index == look_id: game.looked = 0.; game.yaw -= e.relative.x * .0046; game.pitch = clampf(game.pitch + e.relative.y * .0036, -.5, 1.25)
func push_stick(p: Vector2):
	var d := (p - stick_at) / 78.; if d.length() > 1.: d = d.normalized()
	stick = Vector2(d.x, -d.y)

func label(c: Vector2, s: String, px: int, k := CREAM):
	var words := s.split(" ") if s.length() > 6 else PackedStringArray([s]); var y := c.y + px * .34 - (words.size() - 1) * px * .5
	for w in words: draw_string(font, Vector2(c.x - 100, y), w, HORIZONTAL_ALIGNMENT_CENTER, 200, px, k); y += px
func banner(t: String, a: float): # words in the middle, in a box, up to three lines
	var l := []
	for part in t.split("\n"):
		var row := ""
		for w in part.split(" "):
			if font.get_string_size(row + " " + w, 0, -1, 26).x > 620.: l.append(row); row = w
			else: row = w if row == "" else row + " " + w
		l.append(row)
	var wide := 0.; for q in l: wide = maxf(wide, font.get_string_size(q, 0, -1, 26).x)
	var v := get_viewport_rect().size; var b := StyleBoxFlat.new(); b.bg_color = Color(GREEN, .82 * a); b.set_corner_radius_all(14); var at := Vector2(v.x / 2. - wide / 2. - 20., v.y * .25); draw_style_box(b, Rect2(at, Vector2(wide + 40., l.size() * 34. + 20.)))
	for i in l.size(): draw_string(font, at + Vector2(0, 36. + i * 34.), l[i], HORIZONTAL_ALIGNMENT_CENTER, wide + 40., 26, Color(CREAM, a))
func score(): # the score, the time, and the pitch from above
	var B: Football = game.ballgame; var v := get_viewport_rect().size; var x := v.x / 2.; var y := safe().position.y + 14.; var b := StyleBoxFlat.new(); b.bg_color = Color(GREEN, .85); b.set_corner_radius_all(12)
	if B.mode == "pens":
		draw_style_box(b, Rect2(x - 120, y, 240, 52)); for i in 5: draw_circle(Vector2(x + (i - 2) * 42., y + 26), 13., Color(CREAM, .25) if i >= B.shots.size() else Color(.3, .85, .45) if B.shots[i] else Color(.9, .3, .2))
	else:
		draw_style_box(b, Rect2(x - 170, y, 340, 78)); draw_circle(Vector2(x - 146, y + 27), 9., Color(.15, .62, .3)); draw_circle(Vector2(x + 146, y + 27), 9., GOLD); draw_string(font, Vector2(x - 130, y + 35), "Green", 0, -1, 24, CREAM); draw_string(font, Vector2(x + 30, y + 35), "Gold", HORIZONTAL_ALIGNMENT_RIGHT, 100, 24, CREAM); draw_string(font, Vector2(x - 60, y + 37), "%d : %d" % B.goals, HORIZONTAL_ALIGNMENT_CENTER, 120, 32, CREAM)
		var s := maxi(0, ceili(B.clock)); draw_string(font, Vector2(x - 60, y + 67), "%d:%02d" % [s / 60, s % 60], HORIZONTAL_ALIGNMENT_CENTER, 120, 20, GOLD)
		var k := 1.55; var m := Vector2(x, v.y - 92.); var R := Rect2(m - Vector2(B.L, B.W) * k, Vector2(B.L, B.W) * k * 2.); draw_rect(R, Color(GREEN, .5)); draw_rect(R, Color(CREAM, .6), false, 2.); draw_line(m - Vector2(0, B.W * k), m + Vector2(0, B.W * k), Color(CREAM, .4), 2.)
		for q in B.men: draw_circle(m + Vector2(q.p.y, q.p.x) * k, 4.5, Color(.2, .8, .4) if q.team == 0 else GOLD)
		draw_circle(m + Vector2(B.me.p.y, B.me.p.x) * k, 7., CREAM); draw_circle(m + Vector2(B.me.p.y, B.me.p.x) * k, 5., Color(.1, .55, .28)); draw_circle(m + Vector2(B.p.y, B.p.x) * k, 3.5, Color.WHITE)
	if B.hold >= 0. and pads.has("kick"): draw_arc(pads.kick[0], pads.kick[1] + 8., -PI / 2., -PI / 2. + TAU * clampf(B.hold / .9, 0., 1.), 40, GOLD if B.hold < .72 else Color(.95, .35, .2), 9, true) # how hard
func life_lines(): # what to do now, money and energy
	var s: Study = game.study; var r := safe(); var l := s.lines(); var x := r.position.x + 104; var y := r.position.y + 92; var m := Study.money(s.naira); var mw := font.get_string_size(m, 0, -1, 21).x; var w := maxf(mw + 130., maxf(font.get_string_size(l[0], 0, -1, 22).x, font.get_string_size(l[1], 0, -1, 18).x) + 28.)
	var h := 36. + (28. if l[0] != "" else 0.) + (24. if l[1] != "" else 0.); var b := StyleBoxFlat.new(); b.bg_color = Color(GREEN, .78); b.set_corner_radius_all(12); draw_style_box(b, Rect2(x, y, w, h)); draw_string(font, Vector2(x + 14, y + 26), m, 0, -1, 21, GOLD)
	var bx := x + mw + 28.; draw_rect(Rect2(bx, y + 13, 88, 11), Color(CREAM, .25)); draw_rect(Rect2(bx, y + 13, 88. * s.energy, 11), Color(.9, .3, .2) if s.energy < .2 else GOLD if s.energy < .45 else Color(.45, .85, .5)); y += 32.
	if l[0] != "": draw_string(font, Vector2(x + 14, y + 22), l[0], 0, -1, 22, CREAM); y += 28.
	if l[1] != "": draw_string(font, Vector2(x + 14, y + 17), l[1], 0, -1, 18, CREAM)
func way_on_map(m: Vector2): # the way on the round map
	var s: Study = game.study; var k := mini.size.x / 340.; var last = null
	for p in s.way:
		var q: Vector2 = (p - game.pos) * k; q.y = -q.y
		if last != null:
			var a: Vector2 = last; var b := q; var ok := true
			if a.length() > 78. and b.length() > 78. and Geometry2D.get_closest_point_to_segment(Vector2.ZERO, a, b).length() > 78.: ok = false
			if ok:
				var near := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, a, b)
				if a.length() > 78.: a = cut(near, a)
				if b.length() > 78.: b = cut(near, b)
				draw_line(m + a, m + b, GREEN, 7.); draw_line(m + a, m + b, GOLD, 4.)
		last = q
	var to = s.target(); if to != null: var q: Vector2 = (to - game.pos) * k; draw_circle(m + Vector2(q.x, -q.y).limit_length(80.), 8., GREEN); draw_circle(m + Vector2(q.x, -q.y).limit_length(80.), 6., GOLD)
func cut(a: Vector2, b: Vector2) -> Vector2: # where the line from inside leaves the round map
	for i in 7:
		var c := (a + b) / 2.
		if c.length() < 78.: a = c
		else: b = c
	return a
func tags(): # names and words over other players
	var c: Camera3D = game.cam
	if game.net.my_word_t > 0. and game.mode == 0 and not game.drive: over(c, game.pos, game.z + 1.95, "", game.net.my_word, 0.)
	for f in game.net.list: if f.here and not f.hidden and f.dist < 90.: over(c, f.p, f.z + (f.high + .4 if f.ride else 1.95 if f.body.clip != 8 else 1.2), f.name, f.word if f.word_t > 0. else "", f.dist)
func over(c: Camera3D, p: Vector2, h: float, who: String, word: String, far: float):
	var at := Vector3(p.x, h, -p.y); if c.is_position_behind(at) or (far > 3. and game.blocked(p.lerp(game.pos, .5), 1e9)): return
	var q := c.unproject_position(at); var a := clampf((90. - far) / 25., 0., 1.); var px := roundi(lerpf(21., 15., minf(1., far / 50.)))
	if who != "": draw_string_outline(font, q - Vector2(120, 0), who, HORIZONTAL_ALIGNMENT_CENTER, 240, px, 6, Color(GREEN, .8 * a)); draw_string(font, q - Vector2(120, 0), who, HORIZONTAL_ALIGNMENT_CENTER, 240, px, Color(GOLD, a))
	if word != "": var w := font.get_string_size(word, 0, -1, 22).x + 26.; var b := StyleBoxFlat.new(); b.bg_color = Color(CREAM, .95 * a); b.set_corner_radius_all(12); draw_style_box(b, Rect2(q.x - w / 2., q.y - px - 44., w, 36)); draw_string(font, Vector2(q.x - w / 2. + 13., q.y - px - 18.), word, 0, -1, 22, Color(GREEN, a))
func _draw():
	if stage == 0: var s := get_viewport_rect().size; draw_rect(Rect2(0, s.y - 8, s.x * bar, 8), GOLD)
	if stage != 2 or busy(): return
	if dark > 0.: draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(.02, .02, .025, dark))
	tags()
	if said_t > 0.: banner(said, minf(1., said_t * 2.))
	life_lines(); if game.ballgame.on(): score()
	var r := safe(); draw_circle(stick_at, 88, Color(CREAM, .13)); draw_arc(stick_at, 88, 0, TAU, 48, Color(CREAM, .5), 3, true); draw_circle(stick_at + Vector2(stick.x, -stick.y) * 54., 36, Color(CREAM, .85))
	for k in pads:
		var p: Array = pads[k]; var on: bool = held.values().has(k) or (k == "run" and run) or (k == "crouch" and game.moves.duck) or (k == "moves" and picking) or (k == "say" and saying) or (k == "m:" + game.moves.hand); draw_circle(p[0], p[1], GOLD if on else Color(EARTH, .92) if k in ["use", "act"] or k.begins_with("m:") or k.begins_with("s:") else Color(GREEN, .72)); draw_arc(p[0], p[1], 0, TAU, 40, Color(CREAM, .45), 2, true)
		if k == "menu": for y in [-9, 0, 9]: draw_line(p[0] + Vector2(-13, y), p[0] + Vector2(13, y), CREAM, 4)
		else: label(p[0], p[2], 24 if p[1] > 45 else 19, GREEN if on else CREAM)
	if pads.has("run") and game.mode != 2 and game.moves.wind < .995: draw_arc(pads.run[0], pads.run[1] + 7., -PI / 2., -PI / 2. + TAU * game.moves.wind, 40, Color(.9, .3, .2) if game.moves.tired else GOLD, 6, true)
	var x := r.position.x + 104; var w := maxf(font.get_string_size(place_name, 0, -1, 25).x, font.get_string_size(note, 0, -1, 17).x) + 32; var box := StyleBoxFlat.new(); box.bg_color = Color(GREEN, .78); box.set_corner_radius_all(12); draw_style_box(box, Rect2(x, r.position.y + 18, w, 42 if note == "" else 66)); draw_string(font, Vector2(x + 16, r.position.y + 48), place_name, 0, -1, 25, CREAM); if note != "": draw_string(font, Vector2(x + 16, r.position.y + 73), note, 0, -1, 17, Color(CREAM, .9))
	if game.drive and game.mode != 2: var v := str(roundi(absf(game.drive.v) * 3.6)); var c := Vector2(r.position.x + r.size.x / 2., r.end.y - 34); draw_string_outline(bold, c - Vector2(150, 0), v, HORIZONTAL_ALIGNMENT_CENTER, 300, 62, 10, Color(GREEN, .7)); draw_string(bold, c - Vector2(150, 0), v, HORIZONTAL_ALIGNMENT_CENTER, 300, 62, CREAM); draw_string_outline(font, c + Vector2(-100, 22), "km/h", HORIZONTAL_ALIGNMENT_CENTER, 200, 19, 6, Color(GREEN, .7)); draw_string(font, c + Vector2(-100, 22), "km/h", HORIZONTAL_ALIGNMENT_CENTER, 200, 19, CREAM)
	var m := mini.position + mini.size / 2.; way_on_map(m); draw_set_transform(m, -game.yaw); draw_colored_polygon(PackedVector2Array([Vector2(15, 0), Vector2(-10, 10), Vector2(-5, 0), Vector2(-10, -10)]), Color(.66, .09, .18)); draw_set_transform(Vector2.ZERO)
	for f in game.net.list:
		var fp = f.p if f.here else f.far_at
		if fp == null or f.hidden: continue
		var o: Vector2 = (fp - game.pos) / 340. * mini.size.x; draw_circle(m + Vector2(o.x, -o.y).limit_length(80.), 5., GREEN); draw_circle(m + Vector2(o.x, -o.y).limit_length(80.), 4., GOLD)
	var sky_line: String = game.weather.line(); var sw := font.get_string_size(sky_line, 0, -1, 17).x + 24.; var sb := StyleBoxFlat.new(); sb.bg_color = Color(GREEN, .78); sb.set_corner_radius_all(10); draw_style_box(sb, Rect2(r.end.x - 18. - sw, mini.position.y + 176., sw, 28)); draw_string(font, Vector2(r.end.x - 6. - sw, mini.position.y + 197.), sky_line, 0, -1, 17, CREAM)
	if game.net.state != "off": var n: String = "Online: %d player%s" % [game.net.list.size() + 1, "" if game.net.list.is_empty() else "s"] if game.net.on() else game.net.says; var nw := font.get_string_size(n, 0, -1, 17).x + 24.; draw_style_box(sb, Rect2(r.end.x - 18. - nw, mini.position.y + 210., nw, 28)); draw_string(font, Vector2(r.end.x - 6. - nw, mini.position.y + 231.), n, 0, -1, 17, GOLD)
	if tip < 6.: label(Vector2(stick_at.x, stick_at.y - 112), "Move", 21); label(Vector2(r.position.x + r.size.x * .6, r.position.y + r.size.y * .5), "Drag here to look around", 21)
