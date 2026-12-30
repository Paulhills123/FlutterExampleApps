# Checks the player's moves, the people and the traffic without drawing anything.
# godot --headless --path android -s res://tests/life.gd -- moves|mash|crowd|traffic|animals
extends SceneTree
var g; var bad := []; const DT := 1. / 30.
func _init(): run()
func tick(n := 1): for i in n: g.pos = g.pos; var mv: float = g.step(DT); g.traffic.step(DT); g.people.step(DT); g.show_man(DT, mv)
func check(n: String, ok: bool, more = ""): print("ok   " if ok else "FAIL ", n, "  ", more); if not ok: bad.append(n)
func still(): g.hud.let_go(); g.moves.clear(); g.vel = Vector2.ZERO; g.air = false; g.people.want = 0; g.traffic.want = 0; g.people.reset(); g.traffic.reset()
func run():
	await process_frame; change_scene_to_file("res://main.tscn"); await process_frame; await process_frame; g = current_scene
	while g.hud.stage == 0: await process_frame
	g.weather.choose_kind(OS.get_environment("SKY") if OS.has_environment("SKY") else "Sunny"); g.set_time(1)
	g.hud.play(); g.set_process(false); g.auto = false; var c: Campus = g.campus
	var what: String = OS.get_cmdline_user_args()[0]
	match what:
		"moves":
			var low := {}; var tried := {}; for i in c.tops.size(): if c.tops[i] > 0.: var kind := "hedge" if c.tops[i] < 1.2 else "low wall" if c.tops[i] < 1.95 else ""; if kind != "": if not low.has(kind): low[kind] = []
			for i in c.tops.size(): if c.tops[i] > 0.: var kind := "hedge" if c.tops[i] < 1.2 else "low wall" if c.tops[i] < 1.95 else ""; if kind != "": low[kind].append(i)
			for kind in low: for speed in ["still", "run"]:
				var done := 0; var n := 0
				for i in low[kind]:
					var a := Vector2(c.segs[i * 5], c.segs[i * 5 + 1]); var b := Vector2(c.segs[i * 5 + 2], c.segs[i * 5 + 3]); if a.distance_to(b) < 2.4: continue
					var d := (b - a).normalized().orthogonal(); var m := a.lerp(b, .5); var p := m - d * 5.
					still(); if c.push(p, .42, g.parked.filter(func(o): return o.p.distance_to(p) < 12.)).distance_to(p) > .01 or c.push(m + d * 2., .42, g.parked.filter(func(o): return o.p.distance_to(p) < 12.)).distance_to(m + d * 2.) > .01 or c.inside(p.x, p.y) or c.push(p, .42, []).distance_to(p) > .01 or c.push(m + d * 2., .42, []).distance_to(m + d * 2.) > .01 or not c.only_low(p, m) or c.floor_at(m.x + d.x * 2., m.y + d.y * 2.) - c.floor_at(p.x, p.y) > .8 or c.kind(m.x + d.x * 2., m.y + d.y * 2.) == 2: continue
					g.pos = p; g.z = c.floor_at(p.x, p.y); g.yaw = d.angle(); g.face = g.yaw; g.around_at = Vector2(1e9, 0); g.hud.stick = Vector2(0, 1); g.hud.run = speed == "run"; n += 1
					var t := 0; while t < 200 and (g.pos - m).dot(d) < (-.9 if speed == "still" else -1.7): tick(); t += 1
					if speed == "still": g.hud.stick = Vector2.ZERO; tick(20)
					g.hud.jump = true; tick(); g.hud.jump = false; var did: String = g.moves.act.get("n", "air" if g.air else "-"); var gap: float = (g.pos - m).dot(d); g.hud.stick = Vector2.ZERO; tick(90); if (g.pos - m).dot(d) <= .3 and n - done < 5: print("     ", i, " ", c.tops[i], " ", p, " at ", snappedf(gap, .1), " did ", did, " came to ", snappedf((g.pos - m).dot(d), .1), " z ", snappedf(g.z - c.floor_at(g.pos.x, g.pos.y), .1))
					if (g.pos - m).dot(d) > .3 and absf(g.z - c.floor_at(g.pos.x, g.pos.y)) < .2: done += 1
				check("%s, %s" % [kind, speed], done > n * .85, "%d of %d" % [done, n])
			var bn: Array = c.d.benches; var sat := 0; var up := 0
			for i in range(0, bn.size(), maxi(1, bn.size() / 40)):
				still(); var f := Vector2.from_angle(bn[i][3] - PI / 2); g.pos = Vector2(bn[i][0], bn[i][1]) + f * 1.; g.z = c.floor_at(g.pos.x, g.pos.y); g.around_at = Vector2(1e9, 0); g.use(); tick(70); sat += int(g.moves.rest == "bench"); g.hud.stick = Vector2(0, 1); tick(50); up += int(g.moves.rest == "" and g.moves.act.is_empty() and Vector2(bn[i][0], bn[i][1]).distance_to(g.pos) > .6)
			check("sit on a bench and get up", sat == up and sat > 30, "%d sat, %d up of %d benches" % [sat, up, bn.size()])
			still(); g.go(-1100, -612); g.hud.stick = Vector2(0, 1); g.hud.run = true; tick(300); check("gets tired after sprinting", g.moves.tired or g.moves.wind < .4, g.moves.wind); tick(400); check("still moves", g.pos.distance_to(Vector2(-1100, -612)) > 40.)
			still(); g.z += 9.; g.air = true; tick(60); check("falls and lands", not g.air and absf(g.z - c.floor_at(g.pos.x, g.pos.y)) < .1)
			var s = c.d.sc; still(); var climbed := 0; for i in 24: # up the stadium steps
				var a := i * TAU / 24.; g.pos = Vector2(s[0], s[1]) + Vector2.from_angle(a) * 20.; g.z = c.floor_at(g.pos.x, g.pos.y); g.yaw = a; g.face = a; g.hud.stick = Vector2(0, 1); var z0: float = g.z; for k in 500: g.hud.jump = k % 25 == 0; tick()
				if g.z > z0 + 2.: climbed += 1
			print("     reached the stadium steps from ", climbed, " of 24 sides")
		"fall": # the bicycle, being knocked over, getting up, jumping over things while running
			still(); g.set_level(3); var bikes: Array = g.parked.filter(func(o): return o.type == "bike"); check("bicycles stand about", bikes.size() >= 12, bikes.size()); var rode := 0; var off := 0; var stood := 0
			for o in bikes:
				still(); g.go(o.p.x, o.p.y, o.a); var e: Vector2 = o.p + Vector2(0, o.hw + .5).rotated(o.a); g.pos = e; g.z = c.floor_at(e.x, e.y); g.around_at = Vector2(1e9, 0); g.use(); tick(240); if g.drive == null: print("     no ride ", o.p, " ", g.doors.on.get("part")); continue
				g.hud.gas = true; var was: Vector2 = g.pos; tick(80); g.hud.gas = false; if g.pos.distance_to(was) > 3.: rode += 1
				if g.drive: g.use(); tick(160); if g.drive == null: off += 1
				else: off += 1
				tick(140); if not g.drive and g.moves.act.is_empty() and g.moves.tilt == 0. and not c.inside(g.pos.x, g.pos.y): stood += 1
			check("ride a bicycle", rode >= bikes.size() * .7, "%d of %d" % [rode, bikes.size()]); check("get off", off >= bikes.size() * .9, off); check("stand again", stood >= bikes.size() * .9, stood)
			var up := 0; for i in 12: # knocked over in many places, in all directions
				var p: Array = c.d.places[(i * 3) % c.d.places.size()]; still(); g.go(p[1], p[2], p[3]); tick(3); g.moves.knock(Vector2.from_angle(i) * 9.); tick(20); var lay: bool = g.moves.tilt > .5; tick(130); if lay and g.moves.act.is_empty() and g.moves.tilt == 0. and absf(g.z - c.floor_at(g.pos.x, g.pos.y)) < .1 and not c.inside(g.pos.x, g.pos.y): up += 1
			check("knocked down and up again", up == 12, up)
			var hit := 0; var fine := 0; still(); g.go(-1100, -612); g.set_level(4); tick(60)
			for s in g.people.folk.slice(0, 6): if s.job != 2: s.leap = -9.; var a := {p = s.p, a = 0., v = 9., hl = 2.3, hw = .9, z = s.z, dist = s.p.distance_to(g.pos), type = "sedan"}; if g.people.knocked(s, [a]): hit += 1; var k: Crowd.Someone = s; for i in 170: k.far = 5.; if k.down > 0.: g.people.tumble(k, DT); if k.down <= 0. and k.clip in [0, 9]: fine += 1
			check("walkers fall and get up", hit > 0 and hit == fine, "%d fell, %d up" % [hit, fine])
			still(); var over := 0; var n2 := 0; for i in c.tops.size():
				if c.tops[i] <= 0. or c.tops[i] > 1.2 or n2 > 40: continue
				var a := Vector2(c.segs[i * 5], c.segs[i * 5 + 1]); var b := Vector2(c.segs[i * 5 + 2], c.segs[i * 5 + 3]); if a.distance_to(b) < 2.4: continue
				var d := (b - a).normalized().orthogonal(); var m := a.lerp(b, .5); var p := m - d * 5.; still(); if c.push(p, .42, g.parked.filter(func(o): return o.p.distance_to(p) < 12.)).distance_to(p) > .01 or c.push(m + d * 2., .42, []).distance_to(m + d * 2.) > .01 or not c.only_low(p, m) or c.kind(m.x + d.x * 2., m.y + d.y * 2.) == 2 or c.floor_at(m.x + d.x * 2., m.y + d.y * 2.) - c.floor_at(p.x, p.y) > .8: continue
				g.pos = p; g.z = c.floor_at(p.x, p.y); g.yaw = d.angle(); g.face = g.yaw; g.vel = Vector2.ZERO; g.around_at = Vector2(1e9, 0); g.hud.stick = Vector2(0, 1); g.hud.run = true; n2 += 1; g.moves.wind = 1.; tick(75); if (g.pos - m).dot(d) > .3: over += 1
			check("runs over hedges without a tap", over > n2 * .7, "%d of %d" % [over, n2])
		"mash":
			var rng := RandomNumberGenerator.new(); rng.seed = 11; var t0 := Time.get_ticks_msec(); var n := 0
			for place in c.d.places:
				g.go(place[1], place[2], place[3])
				for k in 45:
					var r := rng.randf(); g.yaw += rng.randf_range(-1.2, 1.2); g.hud.stick = Vector2.from_angle(rng.randf() * TAU) * float(rng.randf() < .8); g.hud.run = rng.randf() < .5; g.hud.jump = rng.randf() < .4
					if r < .15: g.moves.crouch()
					elif r < .3: g.moves.do(Moves.LIST[rng.randi() % Moves.LIST.size()][1])
					elif r < .5: g.use()
					elif r < .55 and not g.drive: g.set_mode((g.mode + 1) % 3)
					if g.mode == 2: g.set_mode(0)
					g.hud.gas = rng.randf() < .7; g.hud.brake = not g.hud.gas
					for j in 12:
						tick(); n += 1; var h: float = g.z - c.floor_at(g.pos.x, g.pos.y)
						if not is_finite(g.pos.x) or not is_finite(g.z): bad.append("broken number"); break
						if not g.air and g.moves.act.is_empty() and not g.drive and g.moves.rest != "bench" and absf(h) > 1.4: bad.append(["height", place[0], h])
						if g.air and h > 14.: bad.append(["flying", place[0], h])
						if c.kind(g.pos.x, g.pos.y) == 2 and c.kind(g.pos.x + 1.3, g.pos.y) == 2 and c.kind(g.pos.x - 1.3, g.pos.y) == 2 and c.kind(g.pos.x, g.pos.y + 1.3) == 2 and c.kind(g.pos.x, g.pos.y - 1.3) == 2: bad.append(["inside", place[0], g.pos.round()])
			print(n, " steps, ", (Time.get_ticks_msec() - t0) * 1000 / n, " microseconds each, everything together")
		"crowd":
			var total := 0; var slow := 0; var deep := 0; var road := 0; var worst := 0; var sum := 0; var steps := 0; g.set_level(5)
			for place in [0, 3, 6, 9, 13, 17]:
				var p: Array = c.d.places[mini(place, c.d.places.size() - 1)]; g.go(p[1], p[2], p[3]); var was := {}
				for i in 900:
					g.traffic.step(DT); var t := Time.get_ticks_usec(); g.people.step(DT); t = Time.get_ticks_usec() - t; if i > 2: sum += t; steps += 1; worst = maxi(worst, t)
					if i % 90 == 89:
						for s in g.people.folk:
							if c.kind(s.p.x, s.p.y) == 2 and c.push(s.p, .3, []).distance_to(s.p) > .25: deep += 1
							if s.job == 0: total += 1; slow += int(was.has(s) and was[s].distance_to(s.p) < .7); road += int(c.kind(s.p.x, s.p.y) == 1); was[s] = s.p
				print("     ", p[0], ": ", g.people.folk.size(), " people, ", g.traffic.rides.size(), " vehicles")
			print("     each step ", sum / steps, " microseconds, worst ", worst); check("walkers keep moving", slow < total * .06, "%d of %d stood still" % [slow, total]); check("nobody inside a building", deep < 4, deep); print("     on a road or paving ", 100 * road / total, " %")
		"animals": # they live on open ground, keep out of buildings and get away from people
			var where := {}; var deep := 0; var steps := 0; var sum := 0; var worst := 0; var most := 0; var caught := 0; g.set_level(5)
			for place in c.d.places:
				g.go(place[1], place[2], place[3])
				for i in 500:
					g.clock += DT; if i > 200: g.pos += Vector2.from_angle(place[3]) * 3.5 * DT; g.vel = Vector2(3.5, 0)
					var t := Time.get_ticks_usec(); g.beasts.step(DT); t = Time.get_ticks_usec() - t; if i > 1: sum += t; steps += 1; worst = maxi(worst, t)
					for b in g.beasts.all: where[g.beasts.KINDS[b.kind]] = true; if b.rise == 0. and c.kind(b.p.x, b.p.y) == 2: deep += 1
				most = maxi(most, g.beasts.all.size()); print("     ", place[0], ": ", g.beasts.all.size())
			print("     each step ", sum / steps, " microseconds, worst ", worst); check("every kind is seen", where.size() == 3, where.keys()); check("none inside a building", deep == 0, deep); check("not too many", most <= 30, most)
		"cars": # the driver opens the door, gets in and out, and vehicles that meet push and dent each other
			g.set_level(3); var din := 0; var dout := 0; var n := 0; var slow := 0; var wrong := []
			for type in ["sedan", "suv", "bus", "keke"]:
				var l: Array = g.parked.filter(func(o): return o.type == type)
				for i in 10:
					var o: Dictionary = l[(i * 7) % l.size()]; var side := 1. if i % 2 else -1.; g.go(o.p.x - sin(o.a) * side * 2.2, o.p.y + cos(o.a) * side * 2.2, o.a); still(); g.near_rides(); if g.reach() == null: continue
					n += 1; g.use(); var opened := 0.; var t := 0
					while g.drive == null and t < 300: tick(); t += 1; if not g.doors.on.is_empty() and g.doors.on.car.door: opened = maxf(opened, -g.doors.on.car.door.rotation.y)
					if g.drive == null: wrong.append("%s not in" % type); g.doors.cancel(); continue
					din += 1; slow = maxi(slow, t); if type != "keke" and opened < 1.: wrong.append("%s door shut" % type)
					g.hud.gas = true; tick(30); g.hud.gas = false; g.use(); t = 0; while (g.drive or not g.doors.on.is_empty()) and t < 300: tick(); t += 1
					if t >= 300: wrong.append("%s not out" % type); g.leave()
					elif c.inside(g.pos.x, g.pos.y) or c.push(g.pos, .4, g.near_rides()).distance_to(g.pos) > .3: wrong.append("%s out in a bad place" % type)
					else: dout += 1
			check("in through the door", din == n and n > 25 and wrong.is_empty(), "%d of %d, %d out, slowest %.1f s %s" % [din, n, dout, slow * DT, wrong.slice(0, 6)])
			var hits := 0; var moved := 0; var dents := 0; var through := 0; var tries := 0; var spin := 0; var cost := 0
			for type in ["sedan", "suv", "bus", "keke"]:
				for i in 8:
					var l: Array = g.parked.filter(func(o): return o.type == type); var o: Dictionary = l[(i * 3) % l.size()]; var q = null; g.go(o.p.x, o.p.y); still(); g.board(o, true)
					for e in g.parked: if e != o and e.p.distance_to(o.p) > 4. and (q == null or e.p.distance_to(o.p) < q.p.distance_to(o.p)): q = e
					var d := Vector2.from_angle(q.a + [0., 1.57, .6, 2.6][i % 4]); g.pos = q.p - d * 9.; if c.inside(g.pos.x, g.pos.y) or c.push(g.pos, 1.2, []).distance_to(g.pos) > .05 or not c.only_low(g.pos, q.p): g.leave(); continue
					tries += 1; g.drive.a = d.angle(); g.drive.v = 13.; g.around_at = Vector2(1e9, 0); var was: Vector2 = q.p; var turn: float = q.a; var h := false
					for k in 90:
						tick(); var u := Time.get_ticks_usec(); g.crash.step(DT); cost = maxi(cost, Time.get_ticks_usec() - u); if g.drive.hit > 0.: h = true
						if k > 40 and Crash.meet(g.pos, g.drive.a, o.hl - .25, o.hw - .2, q.p, q.a, q.hl - .25, q.hw - .2).size(): through += 1; break
					hits += int(h); moved += int(q.p.distance_to(was) > .3); spin += int(absf(wrapf(q.a - turn, -PI, PI)) > .05); dents += int(not q.dents.is_empty() and not o.dents.is_empty()); if c.inside(q.p.x, q.p.y): through += 1
					g.leave()
			check("crashes push and dent", tries > 12 and hits > tries * .8 and moved > tries * .7 and dents > tries * .7, "%d tries, %d hit, %d pushed, %d turned, %d dented, step at most %d microseconds" % [tries, hits, moved, spin, dents, cost]); check("not through each other", through == 0, through)
			var p: Array = c.d.places[6]; g.go(p[1], p[2], p[3]); g.traffic.want = 10; var out := 0; var wrecks := 0; var went := 0 # moving vehicles that are hit
			for k in 200: tick()
			for r in g.traffic.rides.slice(0, 6): g.crash.kick(r, Vector2.from_angle(r.a + 1.2) * 7., 1.5); g.crash.stun(r, 7.); g.crash.blow(r, r.p, Vector2(1, 0), 9., null); wrecks += 1
			for k in 600:
				tick(); g.crash.step(DT)
			for r in g.traffic.rides: if c.inside(r.p.x, r.p.y): out += 1
			for r in g.traffic.rides: if r.v > 1.: went += 1
			check("traffic goes on after a crash", wrecks > 2 and out == 0 and went > 0, "%d hit, %d of %d drive again" % [wrecks, went, g.traffic.rides.size()])
		"rooms0", "rooms1", "rooms2": # a third of the buildings each. every door leads into a building one can walk through, and every room can be reached
			var some := 0; var shut := 0; var none := 0; var lost := []; var stuck := []; var kinds := {}; var out := 0; var up := 0; var worst := 0; g.set_level(3); var n := 0
			for b in c.d.buildings:
				var l := Rooms.doors_of(b); n += 1; if l.is_empty(): none += 1; continue
				if n % 3 != int(what.right(1)) or (b.n == "" and n % 12 > 2): continue
				var d: Array = l[l.size() / 2]; var t := Time.get_ticks_usec(); g.enter([b, d], true); worst = maxi(worst, Time.get_ticks_usec() - t); if not g.indoors: shut += 1; continue
				some += 1; var R: Rooms = g.indoors; kinds[R.kind] = kinds.get(R.kind, 0) + 1
				for f in ([0, R.lv - 1] if R.lv > 1 else [0]):
					R.ensure(f); var o: Dictionary = R.floors[f]; var from := Vector2(0, 1.3) if f == 0 else Vector2(R.stair[0] + Rooms.LAND + Rooms.RUN + .6, R.stair[1] + .7); var got := {}; var todo := [Vector2i.ZERO]; got[Vector2i.ZERO] = true
					while not todo.is_empty():
						var q: Vector2i = todo.pop_back(); var p := from + Vector2(q) * .3
						for e in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: var k: Vector2i = q + e; var w := from + Vector2(k) * .3; if not got.has(k) and w.x > R.u0 and w.x < R.u1 and w.y > .25 and w.y < R.deep and R.moved(w, .3, f).distance_to(w) < .12: got[k] = true; todo.append(k)
					for r in o.rooms:
						var ok := false; for k in got: var w := from + Vector2(k) * .3; if w.x > r[0] + .2 and w.x < r[2] - .2 and w.y > r[1] + .2 and w.y < r[3] - .2: ok = true; break
						if not ok: lost.append("%s floor %d %s" % [b.id, f, r[4]])
				if R.lv > 1: # up the stairs and down again
					g.pos = R.to(R.stair[0] + .5, R.stair[1] + .7); g.z = R.z0; for i in 90: g.pos = c.push(g.pos + R.ux * .1, .42, []); g.z = c.floor_at(g.pos.x, g.pos.y)
					if absf(g.z - R.z0 - R.FH) < .1: up += 1
					else: stuck.append("%s up %.1f %s" % [b.id, g.z - R.z0, R.back(g.pos)])
					for i in 90: g.pos = c.push(g.pos - R.ux * .1, .42, []); g.z = c.floor_at(g.pos.x, g.pos.y)
					if absf(g.z - R.z0) > .1: stuck.append("%s down" % b.id)
				g.go_out(true); await process_frame; if c.inside(g.pos.x, g.pos.y) or g.indoors or c.room: out += 1; print("     badly out: ", b.id, " ", b.n)
			print("     ", some, " looked into, ", shut, " locked, ", none, " without a door, kinds ", kinds, ". opening takes at most ", worst / 1000, " ms"); check("every room can be reached", lost.is_empty(), "%d %s" % [lost.size(), lost.slice(0, 12)]); check("stairs lead up and down", stuck.is_empty(), "%d good, %s" % [up, stuck.slice(0, 8)]); check("out into the open", out == 0, out)
		"traffic":
			var off := 0; var seen := 0; var dist := 0.; var hit := 0; var stop := 0; var sum := 0; var steps := 0; var worst := 0; var gone := 0; g.set_level(5)
			for place in [0, 3, 6, 9, 13, 17]:
				var p: Array = c.d.places[mini(place, c.d.places.size() - 1)]; g.go(p[1], p[2], p[3]); g.people.want = 10; var had := {}
				for i in 1800:
					var t := Time.get_ticks_usec(); g.traffic.step(DT); t = Time.get_ticks_usec() - t; if i > 2: sum += t; steps += 1; worst = maxi(worst, t)
					if i % 2 == 0: g.people.step(DT * 2.)
					if i % 30 == 0:
						for r in g.traffic.rides:
							seen += 1; dist += r.v; stop += int(r.v < .3); var e: Array = g.traffic.ends(r.edge, r.to); var q := Geometry2D.get_closest_point_to_segment(r.p, e[0], e[1]); if q.distance_to(r.p) > g.traffic.net.E[r.edge * 6 + 2] * .5 + 1.2: off += 1
							for o in g.traffic.rides: if o != r and o.p.distance_to(r.p) < 1.7: hit += 1
				print("     ", p[0], ": ", g.traffic.rides.size(), " vehicles")
			print("     each step ", sum / steps, " microseconds, worst ", worst, ". average speed ", snappedf(dist / seen * 3.6, .1), " km/h"); check("stay on the road", off < seen * .04, "%d of %d" % [off, seen]); check("do not drive through each other", hit < seen * .02, hit); check("not stuck", stop < seen * .2, "%d of %d standing" % [stop, seen])
	print("problems: ", bad.size(), " ", bad.slice(0, 10)); quit()
