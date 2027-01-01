class_name Relay extends Node
# A small server inside the app, for friends on one Wi-Fi or phone hotspot. No internet is used. Same rules as ../server/server.js.
const PORT := 47615; const CALL := 47616; const MOST := 12
var tcp := TCPServer.new(); var udp := PacketPeerUDP.new(); var guests := []; var next := 1; var beat := 0.; var n := 0; var shout := 0.; var title := ""; var world := ""

func open(who: String, version: String) -> bool:
	title = who; world = version; if tcp.listen(PORT) != OK: return false
	udp.set_broadcast_enabled(true); return true
func close(): 
	for q in guests: q.ws.close()
	guests.clear(); tcp.stop(); udp.close()
static func addresses() -> Array: # this phone's own addresses on home networks and hotspots
	var l := []
	for a in IP.get_local_addresses(): if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.get_slice(".", 1)) in range(16, 32)): l.append(a)
	l.sort_custom(func(a, b): return a.begins_with("192.") and not b.begins_with("192.")); return l
func tell(q: Dictionary, o: Dictionary): if q.ws.get_ready_state() == WebSocketPeer.STATE_OPEN: q.ws.send_text(JSON.stringify(o))
func all(o: Dictionary, but = null): for q in guests: if q.id > 0 and q != but: tell(q, o)

func _process(dt: float):
	shout -= dt
	if shout < 0.: # tell the network that a game is open here
		shout = 2.; var s := ("UNN1|%d|%s" % [guests.size(), title]).to_utf8_buffer(); var l := ["255.255.255.255"]; for a in addresses(): l.append(a.substr(0, a.rfind(".")) + ".255")
		for a in l: udp.set_dest_address(a, CALL); udp.put_packet(s)
	while tcp.is_connection_available():
		var ws := WebSocketPeer.new(); ws.outbound_buffer_size = 32768; ws.inbound_buffer_size = 8192; var c := tcp.take_connection(); if guests.size() >= MOST: c.disconnect_from_host(); continue
		if ws.accept_stream(c) == OK: guests.append({ws = ws, id = 0, name = "", look = [0, 0], at = PackedByteArray(), p = Vector2.ZERO, fresh = false, quiet = 0., dead = false})
	for q in guests:
		var ws: WebSocketPeer = q.ws; ws.poll(); q.quiet += dt; var st := ws.get_ready_state()
		if st == WebSocketPeer.STATE_CLOSED or q.quiet > (30. if q.id else 10.): q.dead = true; ws.close(); continue
		while st == WebSocketPeer.STATE_OPEN and ws.get_available_packet_count() > 0:
			var b := ws.get_packet(); q.quiet = 0.
			if ws.was_string_packet(): words(q, b.get_string_from_utf8())
			elif q.id and b.size() == Net.SIZE and is_finite(b.decode_float(0)) and is_finite(b.decode_float(4)): q.at = b; q.p = Vector2(b.decode_float(0), b.decode_float(4)); q.fresh = true
	for q in guests.filter(func(q): return q.dead): guests.erase(q); if q.id: all({t = "out", id = q.id})
	beat += dt; if beat < .1: return
	beat = 0.; n += 1; var again := n % 20 == 0; var on := guests.filter(func(q): return not q.at.is_empty())
	if n % 30 == 0:
		var b := PackedByteArray([2]); for q in on: var o := b.size(); b.resize(o + 6); b.encode_u16(o, q.id); b.encode_s16(o + 2, roundi(q.p.x)); b.encode_s16(o + 4, roundi(q.p.y))
		for q in guests: if q.id and q.ws.get_ready_state() == WebSocketPeer.STATE_OPEN: q.ws.send(b)
	for q in on:
		var b := PackedByteArray([1])
		for o in on: if o != q and (again or o.fresh) and o.p.distance_squared_to(q.p) < 67600.: var k := b.size(); b.resize(k + 2); b.encode_u16(k, o.id); b.append_array(o.at)
		if b.size() > 1 and q.ws.get_ready_state() == WebSocketPeer.STATE_OPEN: q.ws.send(b)
	for q in on: q.fresh = false

func words(q: Dictionary, s: String):
	var m = JSON.parse_string(s) if s.length() < 400 else null; if not m is Dictionary: return
	if m.get("t") == "hi" and q.id == 0:
		if m.get("v") != 1. or m.get("world") != world: tell(q, {t = "no", why = "Both phones need the same version of the game."}); q.quiet = 9.; return
		q.name = Net.clean(str(m.get("name", ""))); var l = m.get("look"); q.look = [clampi(int(l[0]), 0, 4), clampi(int(l[1]), 0, 13)] if l is Array and l.size() == 2 and l[0] is float and l[1] is float else [0, 0]
		q.id = next; next += 1; tell(q, {t = "you", id = q.id, players = guests.filter(func(o): return o.id and o != q).map(func(o): return [o.id, o.name] + o.look)}); all({t = "in", p = [q.id, q.name] + q.look}, q)
	elif m.get("t") == "say" and q.id and m.get("k") is float and m.k >= 0. and m.k < Net.SAY.size(): all({t = "say", id = q.id, k = int(m.k)}, q)
