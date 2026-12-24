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
	match OS.get_cmdline_user_args()[0]:
		"moves":
			var low := {}; var tried := {}; for i in c.tops.size(): if c.tops[i] > 0.: var kind := "hedge" if c.tops[i] < 1.2 else "low wall" if c.tops[i] < 1.95 else ""; if kind != "": if not low.has(kind): low[kind] = []
			for i in c.tops.size(): if c.tops[i] > 0.: var kind := "hedge" if c.tops[i] < 1.2 else "low wall" if c.tops[i] < 1.95 else ""; if kind != "": low[kind].append(i)
			for kind in low: for speed in ["still", "run"]:
				var done := 0; var n := 0
				for i in low[kind]:
					var a := Vector2(c.segs[i * 5], c.segs[i * 5 + 1]); var b := Vector2(c.segs[i * 5 + 2], c.segs[i * 5 + 3]); if a.distance_to(b) < 2.4: continue
					var d := (b - a).normalized().orthogonal(); var m := a.lerp(b, .5); var p := m - d * 5.
					still(); if c.inside(p.x, p.y) or c.push(p, .42, []).distance_to(p) > .01 or c.push(m + d * 2., .42, []).distance_to(m + d * 2.) > .01 or not c.only_low(p, m) or c.floor_at(m.x + d.x * 2., m.y + d.y * 2.) - c.floor_at(p.x, p.y) > .8 or c.kind(m.x + d.x * 2., m.y + d.y * 2.) == 2: continue
					g.pos = p; g.z = c.floor_at(p.x, p.y); g.yaw = d.angle(); g.face = g.yaw; g.around_at = Vector2(1e9, 0); g.hud.stick = Vector2(0, 1); g.hud.run = speed == "run"; n += 1
					var t := 0; while t < 200 and (g.pos - m).dot(d) < (-.9 if speed == "still" else -1.7): tick(); t += 1
					if speed == "still": g.hud.stick = Vector2.ZERO; tick(20)
					g.hud.jump = true; tick(); g.hud.jump = false; g.hud.stick = Vector2.ZERO; tick(90); if (g.pos - m).dot(d) > .3 and absf(g.z - c.floor_at(g.pos.x, g.pos.y)) < .2: done += 1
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
			print("     each step ", sum / steps, " microseconds, worst ", worst); check("every kind is seen", where.size() == 6, where.keys()); check("none inside a building", deep == 0, deep); check("not too many", most <= 38, most)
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
