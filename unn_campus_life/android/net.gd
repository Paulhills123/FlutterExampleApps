class_name Net extends Node
# Playing together. Each phone sends where its own player is 8 times a second; the server passes that on to players within 260 m.
# Other players are drawn a quarter of a second late, so that they move smoothly between two messages.
# State, 16 bytes: x, y (float), height in 2 cm (int16), facing (uint16), speed in 0.2 m/s (int8), movement (uint8), vehicle (uint16: 0 or number in the list of parked ones + 1)
const SIZE := 16; const SAY := ["Hello!", "How far?", "Follow me", "Wait for me", "I dey come", "Let's race", "Well done!", "Bye"]
const WHERE := "https://raw.githubusercontent.com/Paulhills123/FlutterExampleApps/claude/great-johnson-5kbi6c/unn_campus_life/server/online.json"
class Friend: # also stands in for a vehicle in Traffic.close and near_rides
	var id := 0; var name := ""; var look := [0, 0]; var hidden := false; var body: Crowd.Someone; var log := []; var last := -1e9; var here := false; var word := ""; var word_t := 0.; var far_at = null
	var ride := 0; var car = null; var p := Vector2.ZERO; var z := 0.; var a := 0.; var v := 0.; var st := 0.; var hl := 2.; var hw := .9; var high := 1.8; var gone := true; var dist := 0.; var type := ""; var moving := true; var loose = null; var dents := []; var hurt := 0.; var mat = null; var door := 0.
var g: Node; var ws: WebSocketPeer; var url := ""; var room := ""; var state := "off" # off, asking, waking, joining, on, waiting
var id := 0; var friends := {}; var relay: Relay; var ear: PacketPeerUDP; var games := {} # games on this Wi-Fi: address -> {name, n, t}
var says := ""; var clock := 0.; var sent := 0.; var was := PackedByteArray(); var since := 0.; var tries := 0; var again := 0.; var frozen := PackedByteArray(); var ask: HTTPRequest; var ask_for := ""; var list: Array[Friend] = []; var my_word := ""; var my_word_t := 0.; var waved := 0.; var info := {}
signal changed

func _init(game: Node): g = game; process_mode = PROCESS_MODE_ALWAYS
func _ready(): ask = HTTPRequest.new(); ask.use_threads = true; ask.timeout = 100.; ask.body_size_limit = 20000; ask.request_completed.connect(answer); add_child(ask)
static func clean(s: String) -> String:
	var o := ""
	for c in s.strip_edges(): if c.unicode_at(0) > 191 or c.is_valid_identifier() or c.is_valid_int() or c in [" ", ".", "-"]: o += c
	while "  " in o: o = o.replace("  ", " ")
	o = o.substr(0, 14).strip_edges(); return o if o != "" else "Student"
func world() -> String: return ProjectSettings.get_setting("application/config/version")
func tell(s: String): says = s; changed.emit()
func on() -> bool: return state == "on"

# ---------- joining and leaving
func join_internet(code: String):
	leave(); room = code; tries = 0; state = "asking"; ask_for = "where"; tell("Looking for the online server..."); if ask.request(WHERE) != OK: failed("Check your internet and try again.")
func join_wifi(address: String): leave(); room = ""; tries = 0; url = "ws://%s:%d" % [address.strip_edges(), Relay.PORT]; dial()
func host():
	leave(); relay = Relay.new(); add_child(relay)
	if not relay.open(clean(g.cfg.get_value("net", "name", "")), world()): relay.close(); relay.queue_free(); relay = null; failed("Could not open a game here. Close other copies of the game first."); return
	url = "ws://127.0.0.1:%d" % Relay.PORT; dial()
func leave(note := ""):
	ask.cancel_request(); state = "off"; if ws: ws.close(1000); for i in 3: ws.poll()
	ws = null; for f in friends.values(): forget(f)
	friends.clear(); list.clear(); id = 0; if relay: relay.close(); relay.queue_free(); relay = null
	tell(note)
func failed(why: String): leave(why)
func answer(ok: int, code: int, _h, body: PackedByteArray):
	if state == "asking":
		var o = JSON.parse_string(body.get_string_from_utf8()) if ok == HTTPRequest.RESULT_SUCCESS and code == 200 else g.cfg.get_value("net", "where", null)
		if not o is Dictionary: failed("No answer. Check your internet and try again."); return
		info = o; g.cfg.set_value("net", "where", o); url = str(o.get("server", "")); if not url.begins_with("wss://"): url = ""; failed("The internet server is not switched on yet. You can already play together on one Wi-Fi or hotspot, below."); return
		state = "waking"; tell("Waking the server up. The first time this can take a minute..."); if ask.request("https://" + url.trim_prefix("wss://")) != OK: failed("Check your internet and try again.")
	elif state == "waking":
		if ok == HTTPRequest.RESULT_SUCCESS and code == 200: dial()
		else: lost()
func dial():
	state = "joining"; since = 0.; tell("Joining..."); ws = WebSocketPeer.new(); ws.handshake_headers = PackedStringArray(); ws.inbound_buffer_size = 65536
	if ws.connect_to_url(url) != OK: lost()
func lost(): # try again by itself, a little later each time
	var again_soon := state == "on" or tries > 0; ws = null; for f in friends.values(): forget(f)
	friends.clear(); list.clear(); id = 0; tries += 1
	if tries > 6 or not again_soon: failed("Could not reach the game. " + ("Are both phones on the same Wi-Fi or hotspot?" if url.begins_with("ws:") else "Try again in a minute.")); return
	state = "waiting"; again = minf(20., 1.5 * tries); tell("Connection lost. Trying again...")

func listen(yes: bool): # look for games on this Wi-Fi while the page is open
	if not yes and ear: ear.close(); ear = null; games.clear()
	if not yes or ear: return
	ear = PacketPeerUDP.new()
	if ear.bind(Relay.CALL) != OK: ear = null

func _process(dt: float):
	clock += dt; since += dt
	if ear:
		var old := games.size()
		while ear.get_available_packet_count() > 0:
			var s := ear.get_packet().get_string_from_utf8().split("|"); var a := ear.get_packet_ip()
			if s.size() == 3 and s[0] == "UNN1" and not a in Relay.addresses(): games[a] = {name = clean(s[2]), n = int(s[1]), t = clock}
		for a in games.keys(): if clock - games[a].t > 7.: games.erase(a)
		if games.size() != old: changed.emit()
	if state == "waiting":
		again -= dt; if again < 0.: dial()
	if not ws: return
	ws.poll(); var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN and state == "joining" and id == 0 and since >= 0.: since = -1e9; ws.send_text(JSON.stringify({t = "hi", v = 1, world = world(), room = room, name = clean(g.cfg.get_value("net", "name", "")), look = g.cfg.get_value("net", "look", [0, 0])}))
	while ws and st == WebSocketPeer.STATE_OPEN and ws.get_available_packet_count() > 0:
		var b := ws.get_packet()
		if ws.was_string_packet(): hear(b.get_string_from_utf8())
		else: places(b)
	if not ws: return
	if st == WebSocketPeer.STATE_CLOSED or (st == WebSocketPeer.STATE_CONNECTING and since > 25.): lost(); return
	if state == "on" and g.playing:
		sent += dt
		if sent < .125: return
		var s := mine()
		if s != was or sent > 2.: sent = 0.; was = s; ws.send(s)

func hear(s: String):
	var m = JSON.parse_string(s); if not m is Dictionary: return
	match m.get("t"):
		"you":
			id = int(m.id); state = "on"; tries = 0; was = PackedByteArray(); for q in m.players: meet(q)
			tell("")
		"in": meet(m.p); changed.emit()
		"out":
			var f = friends.get(int(m.id)); if f: forget(f); friends.erase(f.id); list.erase(f); changed.emit()
		"say":
			var f = friends.get(int(m.id)); if f and m.k is float and int(m.k) in range(SAY.size()) and not f.hidden: f.word = SAY[int(m.k)]; f.word_t = 5.
		"no": failed(str(m.get("why", "")).substr(0, 120))
func meet(q: Array):
	var f := Friend.new(); f.id = int(q[0]); f.name = clean(str(q[1])); f.look = [clampi(int(q[2]), 0, 4), clampi(int(q[3]), 0, 13)]; var s := Crowd.Someone.new(); s.who = f.look[0]; s.shirt = shirt(f.look[1]); s.job = 1; f.body = s; friends[f.id] = f; list.append(f)
static func shirt(i: int) -> Color: return Color.hex((Crowd.SHIRTS[i] << 8) | 255).lerp(Color.WHITE, .04)
func forget(f: Friend): get_out(f); if f.car: f.car.g.queue_free(); f.car = null

func places(b: PackedByteArray):
	if b.is_empty(): return
	if b[0] == 2:
		for i in range(1, b.size() - 5, 6): var f = friends.get(b.decode_u16(i)); if f: f.far_at = Vector2(b.decode_s16(i + 2), b.decode_s16(i + 4))
	elif b[0] == 1:
		for i in range(1, b.size() - SIZE - 1, SIZE + 2):
			var f = friends.get(b.decode_u16(i)); if not f: continue
			var o := i + 2; var s := {t = clock, p = Vector2(b.decode_float(o), b.decode_float(o + 4)), z = b.decode_s16(o + 8) * .02, a = b.decode_u16(o + 10) / 65536. * TAU, v = b.decode_s8(o + 12) * .2, c = mini(b[o + 13], Crowd.CLIPS.size() - 1), r = b.decode_u16(o + 14)}
			if not s.p.is_finite() or s.r > g.parked.size(): continue
			if f.log and f.log.back().p.distance_to(s.p) > 25.: f.log.clear() # travelled
			elif f.log and s.t - f.log.back().t > .4: var was_at: Dictionary = f.log.back().duplicate(); was_at.t = s.t - .13; f.log.append(was_at) # it stood still until now
			f.log.append(s); f.last = clock; if f.log.size() > 12: f.log.pop_front()

# ---------- what this phone sends
func mine() -> PackedByteArray:
	if g.mode == 2 and not frozen.is_empty(): return frozen # the body stays where it was while the drone flies
	var b := PackedByteArray(); b.resize(SIZE); var m: Moves = g.moves; var v: float = g.vel.length(); var c := 0; var r := 0; var a: float = g.face; var quiet: bool = g.hud.busy(); if quiet: v = 0.
	if g.drive: v = 0. if quiet else g.drive.v; r = g.parked.find(g.drive.o) + 1; a = g.drive.a; c = 10
	elif not m.act.is_empty(): c = {roll = 15, climb = 16, vault = 16, sitdown = 7, standup = 0, land = 12}.get(m.act.n, 0)
	elif m.rest != "": c = {bench = 7, ground = 8, dance = 17, dance2 = 18}.get(m.rest, 0); v = 0.
	elif g.air: c = 14
	elif m.duck: c = 13 if v > .2 else 12
	elif m.hand == "phone": c = 6 if v > .3 else 5
	elif waving(): c = 9
	elif v > 4.4: c = 11
	elif v > 2.2: c = 2
	elif v > .2: c = 1
	elif m.hand == "talk": c = 3
	b.encode_float(0, snappedf(g.pos.x, .01)); b.encode_float(4, snappedf(g.pos.y, .01)); b.encode_s16(8, clampi(roundi(g.z * 50.), -32768, 32767)); b.encode_u16(10, int(fposmod(a, TAU) / TAU * 65536.) & 0xffc0); b.encode_s8(12, clampi(roundi(v * 5.), -127, 127)); b[13] = c; b.encode_u16(14, r)
	frozen = b; return b
func waving() -> bool: var h: Dictionary = g.man.half; return not h.is_empty() and h.c == g.man.names.wave and g.vel.length() < .4
func say(i: int):
	if on() and my_word_t < 4.: my_word = SAY[i]; my_word_t = 5.; ws.send_text(JSON.stringify({t = "say", k = i}))

# ---------- each picture, called by game.gd
func step(dt: float):
	my_word_t -= dt; g.people.guests.clear(); var late := clock - .25
	for f in list:
		f.word_t -= dt; f.here = clock - f.last < 5. and not f.log.is_empty(); if not f.here: get_out(f); f.gone = true; continue
		while f.log.size() > 2 and f.log[1].t < late: f.log.pop_front()
		var A: Dictionary = f.log[0]; var B: Dictionary = f.log[1] if f.log.size() > 1 else A; var k := clampf((late - A.t) / maxf(.01, B.t - A.t), 0., 1.3) if B != A else 0.; var N := B if k > .5 else A
		f.p = A.p.lerp(B.p, k); f.z = lerpf(A.z, B.z, k); f.a = lerp_angle(A.a, B.a, minf(k, 1.)); f.v = lerpf(A.v, B.v, minf(k, 1.)); f.dist = f.p.distance_to(g.pos)
		if N.r != f.ride: get_out(f); if N.r: get_in(f, N.r)
		if f.ride: roll(f, dt)
		elif not f.hidden:
			var s := f.body; s.p = f.p; s.z = f.z; s.a = f.a; s.far = f.dist; var Q: Array = g.people.info[s.who][s.clip]; s.t += dt * (maxf(.4, absf(f.v) / Q[3]) if Q[3] > 0. else 1.)
			if s.clip in [14, 15, 16]: s.t = minf(s.t, Q[2] - .02) # once only
			if s.mixed < 1.: s.mixed = minf(1., s.mixed + dt * 5.)
			if s.clip != N.c: g.people.change(s, N.c); if N.c in [14, 15, 16]: s.t = 0.
			g.people.guests.append(s)
func cars() -> Array: return list.filter(func(f): return f.ride > 0 and f.here)
func get_in(f: Friend, r: int):
	var o: Dictionary = g.parked[r - 1]; f.ride = r; f.type = o.type; f.hl = o.hl; f.hw = o.hw; f.high = o.high; f.gone = false
	if not (g.drive and g.drive.o == o): o.gone = true; g.settle(o)
	if f.car: f.car.g.queue_free()
	f.car = g.car(o.type, o.c); add_child(f.car.g); f.door = 1.; if o.mat: Crash.dress(f.car, o.mat)
	f.st = 0.; g.around_at = Vector2(1e9, 0)
func get_out(f: Friend): # the vehicle stays where they left it
	if not f.ride: return
	var o: Dictionary = g.parked[f.ride - 1]; f.ride = 0; f.gone = true; if f.car: f.car.g.queue_free(); f.car = null
	if (g.drive and g.drive.o == o) or list.any(func(q): return q.ride and g.parked[q.ride - 1] == o): return
	o.p = f.p; o.a = f.a; o.z = f.z; o.gone = false; g.settle(o); g.around_at = Vector2(1e9, 0)
	if not g.drive and g.mode != 2: g.pos = g.campus.push(g.pos, .42, [o])
func roll(f: Friend, dt: float):
	var c := Vector2.from_angle(f.a); var i: Dictionary = g.rides[f.type]; var l: float = i.base / 2.; var F: float = g.campus.floor_at(f.p.x + c.x * l, f.p.y + c.y * l); var B: float = g.campus.floor_at(f.p.x - c.x * l, f.p.y - c.y * l); f.z = (F + B) / 2.
	var t := Transform3D(Basis(Vector3.UP, f.a) * Basis(Vector3.BACK, atan2(F - B, i.base)), Vector3(f.p.x, f.z, -f.p.y)); f.car.g.transform = t; for w in f.car.wheels: w[1].rotation.z -= f.v * dt / w[3]
	if f.door > 0.: f.door = maxf(0., f.door - dt * .9); Doors.swing(f.car, sin(f.door * PI))
	f.car.body.material_override.set_shader_parameter("headlights", 1. if g.dim else 0.)
	if i.open and not f.hidden: var h: float = g.people.info[f.look[0]][10][4]; g.people.riders.append([f.look[0], t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(i.seat[0], i.seat[2] - h + .07, -i.seat[1])), 10, 0., f.body.shirt])
func go_to(f: Friend) -> bool:
	var p = f.p if f.here else f.far_at; if p == null: return false
	if g.mode == 2: g.set_mode(0)
	g.go(p.x + 1.6, p.y + 1.2); return true
func _notification(w: int): if w == NOTIFICATION_APPLICATION_RESUMED and state == "on" and ws: ws.poll(); if w == NOTIFICATION_WM_CLOSE_REQUEST and ws: leave()
