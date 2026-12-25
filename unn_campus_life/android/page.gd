class_name Page extends Control
# The "Play together" page: name and look, the internet campus, a private code, games on this Wi-Fi, and who is here.
const WHO := ["Man, casual", "Man, open shirt", "Man, suit", "Woman, casual", "Woman, smart"]
var h: Hud; var roll: ScrollContainer; var box: VBoxContainer; var head: Label; var state: Label; var off: VBoxContainer; var on: VBoxContainer; var who: HFlowContainer; var shirts: HFlowContainer; var near: VBoxContainer; var people: VBoxContainer; var called: LineEdit; var code: LineEdit; var address: LineEdit; var own: Label; var old := -1.; var far := []

func _init(hud: Hud):
	h = hud; set_anchors_and_offsets_preset(PRESET_FULL_RECT); visible = false; add_child(h.shade(Color(Hud.GREEN, .95)))
	var sc := ScrollContainer.new(); roll = sc; sc.set_anchors_and_offsets_preset(PRESET_FULL_RECT); sc.offset_left = 60; sc.offset_right = -60; sc.offset_top = 24; sc.offset_bottom = -20; sc.follow_focus = true; add_child(sc)
	box = VBoxContainer.new(); box.size_flags_horizontal = SIZE_EXPAND_FILL; box.add_theme_constant_override("separation", 12); sc.add_child(box)
	var top := HBoxContainer.new(); box.add_child(top); head = h.text("Play together", 44); head.size_flags_horizontal = SIZE_EXPAND_FILL; top.add_child(head); var b := h.button("Back", shut); b.name = "back"; top.add_child(b)
	state = h.text("", 22); state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; state.modulate = Hud.GOLD; box.add_child(state)
	off = part(); on = part(); box.add_child(off); box.add_child(on)
	off.add_child(h.text("Your name in the game (a nickname, not your full name)", 20)); called = field("Student", 14); off.add_child(called)
	off.add_child(h.text("How others see you", 20)); who = flow(); off.add_child(who); shirts = flow(); off.add_child(shirts)
	for i in WHO.size(): who.add_child(h.button(WHO[i], func(): look(0, i)))
	for i in Crowd.SHIRTS.size(): var c := Button.new(); c.focus_mode = FOCUS_NONE; c.custom_minimum_size = Vector2(54, 54); c.pressed.connect(func(): look(1, i)); shirts.add_child(c)
	off.add_child(h.text("On the internet", 28)); var r := flow(); off.add_child(r); r.add_child(button("Join the campus", func(): begin(func(): h.game.net.join_internet("")))); code = field("Friends' code", 10); r.add_child(code); r.add_child(button("Join with code", with_code))
	off.add_child(small("A code makes a private game: agree on one word, and everybody who types it meets there."))
	off.add_child(h.text("On one Wi-Fi or phone hotspot (no internet needed)", 28)); r = flow(); off.add_child(r); r.add_child(button("Start a game here", func(): begin(h.game.net.host))); address = field("Address", 15); r.add_child(address); r.add_child(button("Join address", with_address))
	near = part(); off.add_child(near); off.add_child(small("One phone starts the game and stays open. The others connect to the same Wi-Fi or to its hotspot, then its name shows here."))
	own = h.text("", 22); own.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; on.add_child(own); r = flow(); on.add_child(r); r.add_child(button("Back to campus", func(): shut(); if h.stage == 1: h.play())); r.add_child(button("Leave the game", func(): h.game.net.leave("You left the game.")))
	on.add_child(h.text("Who is here", 28)); people = part(); on.add_child(people); on.add_child(small("Hide makes a player and their words disappear on your phone only."))
func part() -> VBoxContainer: var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); return v
func flow() -> HFlowContainer: var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 10); f.add_theme_constant_override("v_separation", 10); return f
func button(s: String, f: Callable) -> Button: return h.button(s, f)
func small(s: String) -> Label: var l := h.text(s, 18); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.modulate.a = .85; return l
func field(s: String, most: int) -> LineEdit:
	var l := LineEdit.new(); l.placeholder_text = s; l.max_length = most; l.custom_minimum_size = Vector2(270, 54); l.size_flags_horizontal = SIZE_SHRINK_BEGIN; l.context_menu_enabled = false; l.select_all_on_focus = true; return l

func open():
	var c: ConfigFile = h.game.cfg; h.let_go(); called.text = c.get_value("net", "name", ""); code.text = c.get_value("net", "code", ""); address.text = c.get_value("net", "address", ""); visible = true; h.game.sound.engine.stop(); paint(); h.game.net.listen(true); if not h.game.net.changed.is_connected(show_all): h.game.net.changed.connect(show_all)
	show_all(); h.queue_redraw()
func shut():
	keep(); visible = false; h.game.net.listen(false); h.clock = 9.; h.game.hold = 3.; h.queue_redraw()
func keep(): var c: ConfigFile = h.game.cfg; c.set_value("net", "name", Net.clean(called.text) if called.text.strip_edges() != "" else ""); c.set_value("net", "code", code.text.strip_edges()); c.set_value("net", "address", address.text.strip_edges()); h.game.save()
func look(i: int, k: int): var l: Array = h.game.cfg.get_value("net", "look", [0, 0]).duplicate(); l[i] = k; h.game.cfg.set_value("net", "look", l); paint()
func paint():
	var l: Array = h.game.cfg.get_value("net", "look", [0, 0])
	for i in who.get_child_count(): who.get_child(i).modulate = Hud.GOLD if i == l[0] else Color.WHITE
	for i in shirts.get_child_count():
		var s := StyleBoxFlat.new(); s.bg_color = Net.shirt(i); s.set_corner_radius_all(12); s.border_color = Hud.GOLD; s.set_border_width_all(6 if i == l[1] else 0)
		for k in ["normal", "hover", "pressed"]: shirts.get_child(i).add_theme_stylebox_override(k, s)
func begin(f: Callable): keep(); f.call()
func with_code():
	if code.text.strip_edges().length() < 4: h.game.net.tell("Type a code of 4 to 10 letters or numbers first."); return
	begin(func(): h.game.net.join_internet(code.text.strip_edges()))
func with_address():
	if not address.text.strip_edges().is_valid_ip_address(): h.game.net.tell("Type the address shown on the phone that started the game, like 192.168.43.1"); return
	begin(func(): h.game.net.join_wifi(address.text))

func _process(dt: float):
	if visible and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD): # room for the phone's keyboard
		var up := -20. - DisplayServer.virtual_keyboard_get_height() * get_viewport_rect().size.y / maxf(1., DisplayServer.window_get_size().y)
		if absf(up - roll.offset_bottom) > 1.: roll.offset_bottom = up; var f := get_viewport().gui_get_focus_owner(); if f and roll.is_ancestor_of(f): roll.ensure_control_visible.call_deferred(f)
	# how far away everybody is
	old -= dt; if not visible or old > 0.: return
	old = 1.
	for q in far: if is_instance_valid(q[1]): q[1].text = line(q[0])
func line(f: Net.Friend) -> String: var where = f.p if f.here else f.far_at; return f.name + ("   %d m away" % roundi(where.distance_to(h.game.pos)) if where != null else "")
func show_all():
	if not visible: return
	var n: Net = h.game.net; var idle := n.state == "off"; off.visible = idle; on.visible = not idle; state.text = n.says if n.says != "" else "" if idle else "You are in. Tap Back to campus to play."
	if idle and n.info.get("latest", n.world()) != n.world(): state.text += "  A newer version of the game is out: ask for it, so that you can meet everybody."
	for c in near.get_children(): c.queue_free()
	for a in n.games: near.add_child(button("Join %s's game (%d there)" % [n.games[a].name, n.games[a].n], func(): begin(func(): n.join_wifi(a))))
	own.text = "Your friends join with this address if your game does not show on their phone: " + "  or  ".join(Relay.addresses()) if n.relay and Relay.addresses() else "Turn on Wi-Fi or your hotspot first, then start again. This phone is on no local network now." if n.relay else "Private code: " + n.room.to_upper() if n.room != "" else ""
	far.clear(); for c in people.get_children(): c.queue_free()
	if n.on() and n.list.is_empty(): people.add_child(h.text("Nobody else yet. Tell a friend to join.", 20))
	for f in n.list:
		var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 10); var l := h.text(line(f), 22); far.append([f, l]); l.custom_minimum_size.x = 420; r.add_child(l); people.add_child(r)
		r.add_child(button("Go to", func():
			if h.game.playing and n.go_to(f): shut())); r.add_child(button("Show" if f.hidden else "Hide", func(): f.hidden = not f.hidden; show_all()))
