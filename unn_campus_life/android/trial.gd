class_name Trial extends Control
# The lock of the trial copy (export preset "Trial"). It plays for DAYS from the first opening, then asks for a code.
# A code fits one number shown on one phone, once. The key that makes codes is trial.key, never in Git; Paul's private page holds it too.
const DAYS := 2.; const FILE := "user://pass.dat"; const TIMES := [1, 2, 7, 30, 0] # days a code can give, 0 for ever
const ABC := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
static var test := false
static func on() -> bool: return test or OS.has_feature("trial")
static func letters(key: String, number: String, days: int) -> String: # eight letters, the same sum as on the page
	var d := Crypto.new().hmac_digest(HashingContext.HASH_SHA256, key.to_utf8_buffer(), ("%s|%d" % [number, days]).to_utf8_buffer()); var s := ""
	for i in 8: s += ABC[d[i] & 31]
	return s
var h: Hud; var key := ""; var until := 0.; var seen := 0.; var n := 0; var ever := false; var wait := 0.; var warned := false; var number: Label; var typed: LineEdit; var note: Label; var left: Label

func _init(hud: Hud):
	h = hud; key = FileAccess.get_file_as_string("res://trial.key").strip_edges(); var f := ConfigFile.new(); var now := Time.get_unix_time_from_system()
	if f.load_encrypted_pass(FILE, "unn" + key.left(8)) == OK: until = f.get_value("t", "until", 0.); seen = f.get_value("t", "seen", now); n = f.get_value("t", "n", 0); ever = f.get_value("t", "ever", false)
	else: until = now + DAYS * 86400.; seen = now
	seen = maxf(seen, now); keep()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); visible = false; add_child(h.shade(Hud.GREEN)); var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(PRESET_FULL_RECT); v.offset_left = 90; v.offset_right = -90; v.offset_top = 40; v.add_theme_constant_override("separation", 14); add_child(v)
	v.add_child(h.text("Your trial has ended", 48, h.bold)); v.add_child(wrap_("Thank you for playing UNN Campus Life. To go on, send this number to the person who gave you the game. They can give you a code. Your money and level are kept.", 24))
	var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 18); v.add_child(r); number = h.text("", 46, h.bold); number.modulate = Hud.GOLD; r.add_child(number); r.add_child(h.button("Copy number", func(): DisplayServer.clipboard_set(number.text); note.text = "Copied"))
	r = HBoxContainer.new(); r.add_theme_constant_override("separation", 12); v.add_child(r); typed = LineEdit.new(); typed.placeholder_text = "Your code"; typed.max_length = 24; typed.custom_minimum_size = Vector2(330, 62); typed.add_theme_font_size_override("font_size", 30); typed.text_submitted.connect(func(_t): open()); r.add_child(typed)
	r.add_child(h.button("Paste", func(): typed.text = DisplayServer.clipboard_get().left(24))); r.add_child(h.button("Open the game", open)); note = wrap_("", 24); note.modulate = Hud.GOLD; v.add_child(note)
	left = h.text("", 24); left.modulate = Hud.GOLD; var box: Node = h.start.get_node("v"); box.add_child(left); box.move_child(left, 1); look()
func wrap_(s: String, px: int) -> Label: var l := h.text(s, px); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; return l
func keep(): var f := ConfigFile.new(); f.set_value("t", "until", until); f.set_value("t", "seen", seen); f.set_value("t", "n", n); f.set_value("t", "ever", ever); f.save_encrypted_pass(FILE, "unn" + key.left(8))
func phone() -> String: # this phone's number. It changes after each code
	var s := ("%s|%s|%d" % [OS.get_unique_id(), key.right(8), n]).sha256_text(); var x := (s.left(12).hex_to_int() % 90000000) + 10000000; return "%d-%d" % [x / 10000, x % 10000] if x % 10000 > 999 else "%d-%04d" % [x / 10000, x % 10000]
func rest() -> String:
	var s := maxf(0., until - seen); var d := int(s / 86400. + .0005); var hours := int(fmod(s, 86400.) / 3600.)
	if d > 0: return "%d day%s%s" % [d, "" if d == 1 else "s", " %d hours" % hours if hours > 0 and hours < 24 and s > d * 86400. + 3600. else ""]
	return "%d hour%s" % [hours, "" if hours == 1 else "s"] if hours > 0 else "%d minutes" % maxi(1, ceili(s / 60.))
func look(): # locks or opens, and says how long is left
	var shut := not ever and seen >= until; left.text = "" if ever else "Trial copy: %s left" % rest(); left.visible = not ever
	if shut and not visible: number.text = phone(); typed.text = ""; note.text = ""; h.let_go(); h.game.save(); if h.game.net: h.game.net.leave()
	if shut: number.text = phone()
	if shut != visible: visible = shut; AudioServer.set_bus_mute(0, shut)
func open():
	var s := typed.text.to_upper().replace(" ", "").replace("-", "")
	for d in TIMES: if s == letters(key, phone().replace("-", ""), d):
		ever = d == 0; n += 1; seen = maxf(seen, Time.get_unix_time_from_system()); until = seen + d * 86400.; warned = false; keep(); typed.release_focus(); look(); h.say_now("Welcome back! The game is open%s." % (" for good" if ever else " for %d day%s" % [d, "" if d == 1 else "s"]), 5.); return
	note.text = "That code does not fit this number. Check it and try again."
func _process(dt: float): # turning the phone's clock back does not help: time already seen stays seen
	if ever: return
	seen = maxf(seen + dt, Time.get_unix_time_from_system()); wait += dt; if wait < 1.: return
	wait = 0.; look(); if int(seen) % 15 == 0: keep()
	if not visible and not warned and until - seen < 600. and h.stage == 2: warned = true; h.say_now("Your trial ends in %s" % rest(), 5.)
func _notification(w: int): if w in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and not key.is_empty(): keep()
