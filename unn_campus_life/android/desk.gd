class_name Desk extends Control
# The pages of student life: tasks and work, the map of the campus, questions, the workshop test, and buying food. The rules are in study.gd.
var h: Hud; var s: Study; var head: Label; var purse: Label; var box: VBoxContainer; var roll: ScrollContainer; var chart: Chart; var shut_b: Button
var asking := {}; var test := {}; var after: Callable; var tabs: HBoxContainer; var sure := false

class Chart extends Control: # the whole campus. A tap chooses where to go.
	var d: Desk; var pic: Texture2D = load("res://art/map.jpg"); var area := Rect2()
	func fit(): var k := minf(size.x / 1500., size.y / 1165.); var q := Vector2(1500, 1165) * k; area = Rect2((size - q) / 2., q)
	func at(p: Vector2) -> Vector2: var c: Campus = d.h.game.campus; return area.position + Vector2((p.x - c.gx0) / 2884.7, (c.gy0 - p.y) / 2240.4) * area.size
	func back(q: Vector2) -> Vector2: var c: Campus = d.h.game.campus; var e := (q - area.position) / area.size; return Vector2(c.gx0 + e.x * 2884.7, c.gy0 - e.y * 2240.4)
	func _draw():
		fit(); draw_texture_rect(pic, area, false); var w := PackedVector2Array(); for p in d.s.way: w.append(at(p))
		if w.size() > 1: draw_polyline(w, Hud.GREEN, 9.); draw_polyline(w, Hud.GOLD, 5.)
		for p in d.h.game.campus.d.places: draw_circle(at(Vector2(p[1], p[2])), 7., Hud.GREEN); draw_circle(at(Vector2(p[1], p[2])), 5., Hud.CREAM)
		var full := []; for p in d.h.game.campus.d.places: # names, as long as there is room for them
			var q := at(Vector2(p[1], p[2])); var r := Rect2(q + Vector2(9, -9), Vector2(d.h.font.get_string_size(p[0], 0, -1, 15).x + 6., 19)); if full.any(func(e): return e.intersects(r)): continue
			full.append(r); draw_rect(r, Color(Hud.GREEN, .8)); draw_string(d.h.font, r.position + Vector2(3, 15), p[0], 0, -1, 15, Hud.CREAM)
		var to = d.s.target(); if to != null: draw_circle(at(to), 13., Hud.GREEN); draw_circle(at(to), 10., Hud.GOLD)
		var me: Vector2 = at(d.h.game.pos); draw_circle(me, 13., Hud.CREAM); draw_circle(me, 10., Color(.66, .09, .18))
	func _gui_input(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and area.has_point(e.position): d.choose(back(e.position))

func _init(hud: Hud):
	h = hud; set_anchors_and_offsets_preset(PRESET_FULL_RECT); visible = false; add_child(h.shade(Color(Hud.GREEN, .95)))
	var top := HBoxContainer.new(); top.set_anchors_and_offsets_preset(PRESET_TOP_WIDE); top.offset_left = 60; top.offset_right = -60; top.offset_top = 20; top.offset_bottom = 78; top.add_theme_constant_override("separation", 12); add_child(top)
	head = h.text("", 38); head.size_flags_horizontal = SIZE_EXPAND_FILL; head.clip_text = true; top.add_child(head); purse = h.text("", 22); purse.modulate = Hud.GOLD; top.add_child(purse); tabs = HBoxContainer.new(); tabs.add_theme_constant_override("separation", 10); top.add_child(tabs)
	tabs.add_child(h.button("Tasks", func(): show_tasks())); tabs.add_child(h.button("Work", func(): show_work())); tabs.add_child(h.button("Map", func(): show_map())); shut_b = h.button("Back", shut); top.add_child(shut_b)
	roll = ScrollContainer.new(); roll.set_anchors_and_offsets_preset(PRESET_FULL_RECT); roll.offset_left = 60; roll.offset_right = -60; roll.offset_top = 92; roll.offset_bottom = -16; add_child(roll)
	box = VBoxContainer.new(); box.size_flags_horizontal = SIZE_EXPAND_FILL; box.add_theme_constant_override("separation", 12); roll.add_child(box)
	chart = Chart.new(); chart.d = self; chart.set_anchors_and_offsets_preset(PRESET_FULL_RECT); chart.offset_left = 40; chart.offset_right = -40; chart.offset_top = 90; chart.offset_bottom = -14; add_child(chart)
func open(t: String, map := false, with_tabs := true):
	if not visible: h.let_go(); h.game.sound.engine.stop()
	visible = true; head.text = t; chart.visible = map; roll.visible = not map; tabs.visible = with_tabs; purse.visible = not map; shut_b.text = "Back"; purse.text = "%s   Energy %d%%" % [Study.money(s.naira), roundi(s.energy * 100.)]; test = {}; asking = {}; sure = false; roll.scroll_vertical = 0
	for c in box.get_children(): box.remove_child(c); c.queue_free()
	h.queue_redraw()
func shut(): visible = false; test = {}; asking = {}; h.clock = 9.; h.game.hold = 3.; h.queue_redraw()
func words(t: String, px := 22, c := Color.WHITE) -> Label: var l := h.text(t, px); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.modulate = c; box.add_child(l); return l
func row(t: String, more: String, b := "", f := Callable(), c := Color.WHITE): # a line with a button at its end
	var q := HBoxContainer.new(); q.add_theme_constant_override("separation", 16); box.add_child(q); var v := VBoxContainer.new(); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 0); q.add_child(v)
	var l := h.text(t, 25); l.modulate = c; v.add_child(l); var m := h.text(more, 18); m.modulate.a = .85; m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(m)
	if b != "": var k := h.button(b, f); k.custom_minimum_size.x = 150; k.size_flags_vertical = SIZE_SHRINK_CENTER; q.add_child(k)
func then(f: Callable): shut(); f.call()

# ---------- pages
func show_tasks():
	open("Student life: " + s.title()); var m := s.gpa(); words("Results: %s" % ("no test yet" if m < 0. else "%.2f of 5.00" % m) + ("   Now: %s" % s.now.name if not s.now.is_empty() else ""), 20, Hud.GOLD)
	if not s.now.is_empty(): box.add_child(h.button("Give up: " + s.now.name, func(): s.stop("You gave up"); show_tasks()))
	if s.level >= Tasks.LEVELS.size(): words("You finished all five levels. Work and races go on, or begin again as a new student.")
	for t in s.open_tasks():
		var ok: bool = s.done.has(t.id); var more: String = t.say + ("   (%d of %d)" % [mini(int(s.counts.get(t.count, 0)), t.n), t.n] if t.has("count") and not ok else "")
		if ok: row("Done: " + t.name, "Paid " + Study.money(t.pay), "", Callable(), Color(.65, .95, .7))
		elif s.locked(t): row(t.name, t.say + "   Opens when the others are done.")
		elif t.has("count"): row(t.name, "%s   Pays %s" % [more, Study.money(t.pay)], "Go to Work", func(): show_work())
		else: row(t.name, "%s   Pays %s" % [more, Study.money(t.pay)], "Start", func(): then(func(): s.begin_task(t)))
	words("Finish every task to reach the next level. Follow the yellow arrows and the light. Tasks, courses and prices are made up for the game, not real UNN information.", 17).modulate.a = .8
	var b := h.button("Begin again as a new student", func(): pass); b.pressed.connect(anew.bind(b)); b.size_flags_horizontal = SIZE_SHRINK_BEGIN; box.add_child(b)
func anew(b: Button):
	if sure: s.restart(); show_tasks()
	else:
		sure = true; b.text = "Really? Everything is lost. Tap again"
func show_work():
	open("Work and races"); row("Keke ride", "Fetch a passenger and drive gently to their place. The fare grows with the way.", "Start", func(): then(s.work_keke)); row("Delivery", "Carry a parcel from one building to another before the time is up.", "Start", func(): then(s.work_parcel))
	row("Football", "At the stadium: a match of seven against seven, or penalties.", "Play", func(): show_football())
	for r in Tasks.RACES: row(r[1], "%s   Best: %s" % [" - ".join(r[3]), Study.clock(s.best[r[0]]) if s.best.has(r[0]) else "none yet"], "Race", func(): then(func(): s.begin_race(r)))
	words("Medals pay %s for gold, %s for silver and %s for bronze." % [Study.money(3000), Study.money(1500), Study.money(700)], 18)
func show_football():
	open("Football"); var b: Football = h.game.ballgame
	if b.on(): row("You are playing", "Leave the game now? Nothing is won or lost.", "Leave", func(): then(func(): b.stop("You left the game")))
	elif not b.here():
		row("Akanu Ibiam Stadium", "The pitch is there. Follow the yellow arrows, then tap Play football.", "Show way", func(): then(func(): s.goal = {p = b.C, name = "Stadium"}; s.way_to = Vector2(1e9, 0); s.find_way()))
	else:
		for i in 3: row("Match, " + Football.LEVELS[i][0].to_lower(), "Seven against seven, two halves of two minutes. A win pays %s, each goal of yours %s." % [Study.money(Football.LEVELS[i][2]), Study.money(200)], "Play", func(): then(func(): b.begin("match", i)))
		row("Penalties", "Five shots at the keeper. Each goal pays %s." % Study.money(300), "Play", func(): then(func(): b.begin("pens")))
	words("The two teams are made up. Close to the ball you can also just kick it about.", 18)
func show_map():
	open("Tap where you want to go", true); s.way_to = Vector2(1e9, 0); s.find_way(); if not s.goal.is_empty(): shut_b.text = "Start walking" if not h.game.drive else "Start driving"
	chart.queue_redraw()
func choose(p: Vector2):
	var g: Node = h.game; var name := ""; for q in g.campus.d.places: if p.distance_to(Vector2(q[1], q[2])) < 38.: p = Vector2(q[1], q[2]); name = q[0]
	if g.campus.inside(p.x, p.y): # to the door of the building
		for b in g.campus.buildings_near(p):
			var poly := PackedVector2Array(); for i in range(0, b.r.size(), 2): poly.append(Vector2(b.r[i], b.r[i + 1]))
			if not Geometry2D.is_point_in_polygon(p, poly): continue
			if b.n != "": name = b.n.get_slice(" (", 0).get_slice(",", 0)
			var l := Rooms.doors_of(b); if not l.is_empty(): p = Study.out_of(l[l.size() / 2])
			break
	s.goal = {p = p, name = name if name != "" else "a place near " + s.near_name(p)}; s.way_to = Vector2(1e9, 0); s.find_way(); head.text = "To %s, %d m" % [s.goal.name, roundi(s.far)]; shut_b.text = "Start walking" if not g.drive else "Start driving"; chart.queue_redraw()
func food(t: String, l: Array):
	open(t, false, false); for f in l: row(f[0], "%s   Energy +%d%%" % [Study.money(f[1]), roundi(f[2] * 100.)], "Buy", func(): bought(f))
	words("Your energy is %d%%. Prices are made up for the game." % roundi(s.energy * 100.), 18)
func bought(f: Array):
	if s.eat(f): shut(); s.tell("%s. Energy %d%%" % [f[0], roundi(s.energy * 100.)])
	else: head.text = "You need more naira. Try Work."

# ---------- questions: five in a row
func quiz(what: String, f: Callable):
	open("Test", false, false); after = f; var l: Array = Tasks.ASK[what].duplicate(); l.shuffle(); asking = {l = l.slice(0, 5), i = 0, good = 0}; ask()
func ask():
	for c in box.get_children(): box.remove_child(c); c.queue_free()
	var q: Array = asking.l[asking.i]; head.text = "Question %d of %d" % [asking.i + 1, asking.l.size()]; words(q[0], 32); var l: Array = q.slice(1); l.shuffle()
	for a in l: var b := h.button(a, func(): pass); b.set_meta("a", a); b.add_theme_font_size_override("font_size", 26); b.pressed.connect(answer.bind(b)); box.add_child(b)
func answer(b: Button):
	if asking.is_empty() or asking.has("wait"): return
	var a: String = b.get_meta("a"); var q: Array = asking.l[asking.i]; var ok: bool = a == q[1]; asking.good += int(ok); asking.wait = true
	for c in box.get_children(): if c is Button: c.modulate = Color(.5, 1., .6) if c.get_meta("a") == q[1] else Color(1., .5, .45) if c == b else Color(1, 1, 1, .5)
	if ok: s.chime.play()
	box.add_child(h.button("Next" if asking.i + 1 < asking.l.size() else "Finish", next))
func next():
	asking.erase("wait"); asking.i += 1
	if asking.i < asking.l.size(): ask(); return
	var part: float = float(asking.good) / float(asking.l.size()); var f := after; shut(); f.call(part)

# ---------- the workshop test: stop the needle in the green part
func work(t: String, f: Callable):
	open(t, false, false); after = f; words("Stop the needle in the green part. Three good stops out of five.", 26); var bar := Control.new(); bar.custom_minimum_size = Vector2(0, 150); box.add_child(bar); bar.draw.connect(gauge.bind(bar))
	var b := h.button("Stop", stop_needle); b.custom_minimum_size = Vector2(320, 110); b.size_flags_horizontal = SIZE_SHRINK_CENTER; b.add_theme_font_size_override("font_size", 40); box.add_child(b); test = {bar = bar, t = 0., n = 0, good = 0, at = .5, mid = randf_range(.25, .75), wide = .24, rest = 0., b = b}
func needle() -> float: return .5 - .5 * cos(test.t * (2.1 + test.n * .3))
func gauge(bar: Control):
	if test.is_empty(): return
	var w := bar.size.x; draw_gauge(bar, Rect2(0, 40, w, 60), Color(Hud.CREAM, .25)); draw_gauge(bar, Rect2(w * (test.mid - test.wide / 2.), 40, w * test.wide, 60), Color(.3, .8, .45)); draw_gauge(bar, Rect2(w * test.at - 4., 24, 8, 92), Hud.GOLD)
	for i in 5: bar.draw_circle(Vector2(w / 2. + (i - 2) * 34., 136), 11., Color(.3, .8, .45) if i < test.good else Color(.85, .35, .25) if i < test.n else Color(Hud.CREAM, .3)) # good ones first
func draw_gauge(bar: Control, r: Rect2, c: Color): bar.draw_rect(r, c)
func stop_needle():
	if test.is_empty() or test.rest > 0.: return
	var ok: bool = absf(needle() - test.mid) < test.wide / 2.; test.n += 1; test.good += int(ok); test.rest = .8
	if ok: s.chime.play()
func _process(dt: float):
	if not visible or test.is_empty(): return
	if test.rest > 0.:
		test.rest -= dt
		if test.rest <= 0.:
			if test.good >= 3 or test.n >= 5: var ok: bool = test.good >= 3; var f := after; shut(); f.call(ok); return
			test.mid = randf_range(.2, .8); test.wide = maxf(.14, test.wide - .025)
	else: test.t += dt; test.at = needle()
	test.bar.queue_redraw()
