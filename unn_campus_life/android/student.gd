class_name Student extends Node3D
# The player's body. Walk, jog and run are recorded human movement, blended so that the feet keep time with the ground.
# Everything else (crouch, jump, vault, climb, roll, sit, dance, wave ...) is a recording laid over that, faded in and out.
const CLIPS := ["idle", "walk", "jog", "run", "low", "sneak", "jump", "leap", "vault", "climb", "roll", "land", "sitdown", "seated", "standup", "ground", "wave", "dance", "dance2", "phone", "talk"]
const SPEED := [0., 1.4, 3.36, 5.58] # ground speed at which each recording keeps its feet still
const SNEAK := .89
const UPPER := ["spine", "chest", "neck", "head", "clavL", "armL", "foreL", "handL", "clavR", "armR", "foreR", "handR"]
var names := {} # clip name -> number
var top_half := {} # bones above the hips, for waving and phoning while walking
var skel: Skeleton3D
var tracks := [] # per bone: [bone, track in each clip]
var hip_tracks := []
var hip_bone := -1
var anims := []
var phase := 0.; var still := 0.; var v := 0.; var air := 0.; var lean := 0.; var duck := 0.
var full := {}; var half := {}; var fading := [] # what is laid over the walk: {c clip, t time, rate, loop, w strength, on, off}
var look := 0.; var gaze := 0. # where the head turns
signal step_down

func _init():
	var body: Node3D = load("res://models/student.glb").instantiate(); body.rotation.y = PI / 2; add_child(body)
	skel = body.find_children("*", "Skeleton3D", true, false)[0]; var ap: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
	for n in CLIPS: names[n] = anims.size(); anims.append(ap.get_animation(n))
	ap.active = false; hip_bone = skel.find_bone("hips")
	for b in skel.get_bone_count():
		if skel.get_bone_name(b) in UPPER: top_half[b] = true
		var l := []
		for a in anims:
			var t := -1; for i in a.get_track_count(): if a.track_get_type(i) == Animation.TYPE_ROTATION_3D and String(a.track_get_path(i)).get_slice(":", 1) == skel.get_bone_name(b): t = i
			l.append(t)
		if l.max() >= 0: tracks.append([b, l])
	for a in anims:
		var t := -1; for i in a.get_track_count(): if a.track_get_type(i) == Animation.TYPE_POSITION_3D and String(a.track_get_path(i)).get_slice(":", 1) == "hips": t = i
		hip_tracks.append(t)
	var look := {"skin": "student_skin.jpg", "clothes": "student_clothes.jpg", "shoes": "student_shoes.jpg", "eyes": "student_eyes.jpg", "hair": "student_hair.png", "lashes": "student_lashes.png"}
	for m in body.find_children("*", "MeshInstance3D", true, false):
		var k: String = m.name.replace("student_", ""); var s := StandardMaterial3D.new(); s.albedo_texture = load("res://models/" + look[k]); s.roughness = .55 if k in ["skin", "eyes", "shoes"] else .95; s.metallic_specular = .35
		if k == "clothes": s.normal_enabled = true; s.normal_texture = load("res://models/student_clothes_normal.jpg")
		if k in ["hair", "lashes"]: s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; s.alpha_scissor_threshold = .3; s.cull_mode = BaseMaterial3D.CULL_DISABLED; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_override = s; m.extra_cull_margin = 2.

func hips() -> float: return skel.get_bone_global_pose(hip_bone).origin.y

# start a recording. secs: how long it should take. loop: goes on until stop(). upper: only from the waist up
func play(n: String, secs := 0., loop := false, upper := false, from := 0.):
	var c: int = names[n]; var L: float = anims[c].length; var o := {c = c, t = from * L, rate = L * (1. - from) / secs if secs > 0. else 1., loop = loop, w = 0., on = true, off = Vector3.ZERO, upper = upper}
	stop(upper); if upper: half = o
	else: full = o
func stop(upper := false, shift := Vector3.ZERO): # shift: how far the recording has carried the body, when the game has now moved it there
	var o := half if upper else full
	if o.is_empty(): return
	o.on = false; o.off = shift; fading.append(o); if upper: half = {}
	else: full = {}

func animate(dt: float, speed: float, airborne: bool, turning: float, crouch := false):
	v += (speed - v) * minf(1., dt * 10.); if v < .03: v = 0.
	air += (float(airborne) - air) * minf(1., dt * 9.); duck = move_toward(duck, float(crouch), dt * 3.6)
	var i := 0
	while i < 2 and v > SPEED[i + 1]: i += 1
	var a: Animation = anims[i]; var b: Animation = anims[i + 1]; var k := minf(1., (v - SPEED[i]) / (SPEED[i + 1] - SPEED[i]))
	var beat := maxf(.55, k) / b.length if i == 0 else (1. - k) / a.length + k / b.length; var low: Animation = anims[names.sneak]; if duck > .5: beat = maxf(.5, v / SNEAK) / low.length
	if v > 0.:
		var old := phase; phase = fmod(phase + dt * beat * maxf(1., v / SPEED[3]) * (1. - air * .8), 1.)
		if air < .3 and full.is_empty() and (phase < old or (old < .5 and phase >= .5)): step_down.emit()
	else: phase *= 1. - minf(1., dt * 3.)
	still += dt
	# what the body is doing now, each with its strength: [clip, time, strength, shift]
	var l := []; var up := duck * duck * (3. - 2. * duck)
	if up < 1.:
		if k < .999: l.append([i, fmod(still, a.length) if i == 0 else phase * a.length, (1. - k) * (1. - up), Vector3.ZERO])
		if k > .001: l.append([i + 1, phase * b.length, k * (1. - up), Vector3.ZERO])
	if up > 0.:
		var q := clampf(v / .5, 0., 1.); if q < 1.: l.append([names.low, fmod(still, anims[names.low].length), up * (1. - q), Vector3.ZERO])
		if q > 0.: l.append([names.sneak, phase * low.length, up * q, Vector3.ZERO])
	if air > .01 and full.is_empty(): l.append([3, phase * anims[3].length, air / maxf(.02, 1. - air), Vector3.ZERO])
	var h := []; var all := fading.duplicate(); if not full.is_empty(): all.append(full)
	if not half.is_empty(): all.append(half)
	for o in all:
		var L: float = anims[o.c].length; o.t += dt * o.rate; if o.loop: o.t = fmod(o.t, L)
		elif o.t >= L: o.t = L; if o.on and o.upper: stop(true)
		o.w = move_toward(o.w, float(o.on), dt * (7. if o.on else 5.)); var w: float = o.w * o.w * (3. - 2. * o.w); if w < .002: continue
		(h if o.upper else l).append([o.c, o.t, w, o.off])
	fading = fading.filter(func(o): return o.w > 0.)
	# a full-body recording pushes the others aside by its own strength
	for j in l.size(): for m in range(j + 1, l.size()): if l[m][0] > 5: l[j][2] *= 1. - l[m][2]
	var sum := 0.; for q in l: sum += q[2]
	for t in tracks:
		var r := Quaternion.IDENTITY; var s := 0.
		for q in l: if t[1][q[0]] >= 0 and q[2] > 0.: s += q[2]; var z: Quaternion = anims[q[0]].rotation_track_interpolate(t[1][q[0]], q[1]); r = z if s == q[2] else r.slerp(z, q[2] / s)
		if top_half.has(t[0]): for q in h: if t[1][q[0]] >= 0: r = r.slerp(anims[q[0]].rotation_track_interpolate(t[1][q[0]], q[1]), q[2])
		skel.set_bone_pose_rotation(t[0], r)
	var at := Vector3.ZERO; for q in l: at += (anims[q[0]].position_track_interpolate(hip_tracks[q[0]], q[1]) - q[3]) * (q[2] / sum)
	skel.set_bone_pose_position(hip_bone, at)
	# the head follows the camera a little
	gaze += ((look if full.is_empty() or full.c == names.seated or full.c == names.ground else 0.) - gaze) * minf(1., dt * 4.)
	if absf(gaze) > .02: for q in [["neck", .4], ["head", .6]]: var n := skel.find_bone(q[0]); var g := skel.get_bone_global_pose(skel.get_bone_parent(n)).basis.get_rotation_quaternion(); skel.set_bone_pose_rotation(n, g.inverse() * Quaternion(Vector3.UP, gaze * q[1]) * g * skel.get_bone_pose_rotation(n))
	lean += (clampf(turning * v * .012, -.16, .16) - lean) * minf(1., dt * 6.); basis = Basis(Vector3.UP, rotation.y) * Basis(Vector3.RIGHT, -lean)

# an arm goes out to a door handle: 0 to 1
func reach(w: float):
	for q in [["armR", -1.15], ["foreR", -.35], ["armL", -.12]]: var n := skel.find_bone(q[0]); var r := skel.get_bone_pose_rotation(n); skel.set_bone_pose_rotation(n, r.slerp(Quaternion(Vector3.RIGHT, q[1]) * r, clampf(w, 0., 1.)))

# the right leg swings through a ball. k: 0 to 1
func kick(k: float):
	var w := sin(minf(1., k * 1.15) * PI); var back := 1. - smoothstep(.1, .42, k)
	for q in [["thighR", lerpf(-1.05, .55, back)], ["shinR", lerpf(.1, 1.2, back)], ["armL", -.7], ["armR", .5]]: var n := skel.find_bone(q[0]); skel.set_bone_pose_rotation(n, Quaternion.IDENTITY.slerp(Quaternion(Vector3.RIGHT, q[1]), w) * skel.get_bone_pose_rotation(n))

# hands on the wheel and knees bent. w: how far sitting has got, laid over what the body does now
func sit(w := 1.):
	if w < 1.:
		var was := []; for b in skel.get_bone_count(): was.append(skel.get_bone_pose_rotation(b))
		var h := skel.get_bone_pose_position(hip_bone); sit(); for b in was.size(): skel.set_bone_pose_rotation(b, was[b].slerp(skel.get_bone_pose_rotation(b), w))
		skel.set_bone_pose_position(hip_bone, h.lerp(skel.get_bone_pose_position(hip_bone), w)); return
	full = {}; half = {}; fading.clear(); var a: Animation = anims[0]
	for t in tracks: if t[1][0] >= 0: skel.set_bone_pose_rotation(t[0], a.rotation_track_interpolate(t[1][0], 0.))
	skel.set_bone_pose_position(hip_bone, a.position_track_interpolate(hip_tracks[0], 0.))
	for s in ["L", "R"]:
		var o := .12 if s == "L" else -.12
		for q in [["thigh", -1.42, o], ["shin", 1.35, 0.], ["foot", .05, 0.]]: skel.set_bone_pose_rotation(skel.find_bone(q[0] + s), Quaternion(Vector3.RIGHT, q[1]) * Quaternion(Vector3.BACK, q[2]))
		for q in [["arm", -.75], ["fore", -.45]]: var n := skel.find_bone(q[0] + s); skel.set_bone_pose_rotation(n, Quaternion(Vector3.RIGHT, q[1]) * skel.get_bone_pose_rotation(n))

# riding a bicycle: feet on the pedals, bent over the handlebar. foot: one foot is put down while it stands still
func bones(): # lengths of thigh and shin, measured once
	var p := {}; for n in ["hips", "thighL", "shinL", "footL"]: p[n] = skel.get_bone_global_rest(skel.find_bone(n)).origin
	leg = [p.thighL.distance_to(p.shinL), p.shinL.distance_to(p.footL), p.thighL.y - p.hips.y]
func bend(s: String, x: float, y: float, out := 0.): # brings an ankle to a place x forward and y below the hip joint
	var t: float = leg[0]; var h: float = leg[1]; var L := clampf(Vector2(x, y).length(), absf(t - h) + .02, t + h - .004); var knee := PI - acos(clampf((t * t + h * h - L * L) / (2. * t * h), -1., 1.)); var up := atan2(x, y) + acos(clampf((t * t + L * L - h * h) / (2. * t * L), -1., 1.))
	skel.set_bone_pose_rotation(skel.find_bone("thigh" + s), Quaternion(Vector3.BACK, out) * Quaternion(Vector3.RIGHT, -up)); skel.set_bone_pose_rotation(skel.find_bone("shin" + s), Quaternion(Vector3.RIGHT, knee)); skel.set_bone_pose_rotation(skel.find_bone("foot" + s), Quaternion(Vector3.RIGHT, up - knee + .12))
var leg := []; var ease_feet := Vector2.ZERO
func cycle(turn: float, bar: float, foot: bool):
	if leg.is_empty(): bones()
	var joint := Vector2(Bike.INFO.seat[0], Bike.INFO.seat[2] + .06 + leg[2])
	for s in ["L", "R"]:
		var a := turn + (0. if s == "L" else PI); var p := Vector2(Bike.HUB.x + sin(a) * Bike.ARM - .07, Bike.HUB.y + cos(a) * Bike.ARM + .1); if foot and s == "L": p = Vector2(-.02, .11)
		bend(s, p.x - joint.x, joint.y - p.y, (.1 if foot else -.17) if s == "L" else .17)
	for q in [["spine", .34], ["chest", .24], ["neck", -.16], ["head", -.3]]: var n := skel.find_bone(q[0]); skel.set_bone_pose_rotation(n, Quaternion(Vector3.RIGHT, q[1]) * skel.get_bone_pose_rotation(n))
	for s in ["L", "R"]: var o := 1. if s == "L" else -1.; for q in [["arm", -.42 - bar * .25 * o], ["fore", .12]]: var n := skel.find_bone(q[0] + s); skel.set_bone_pose_rotation(n, Quaternion(Vector3.RIGHT, q[1]) * skel.get_bone_pose_rotation(n))
# arms and legs fall loosely, for somebody who has been knocked over
func limp(w: float, t: float):
	for q in [["thighL", -.35, .12], ["thighR", -.12, -.16], ["shinL", .7, 0.], ["shinR", .3, 0.], ["armL", -.25, .9], ["armR", .1, -.7], ["foreL", -.5, 0.], ["foreR", -.3, 0.], ["head", -.15, .1]]:
		var n := skel.find_bone(q[0]); var r := skel.get_bone_pose_rotation(n); skel.set_bone_pose_rotation(n, r.slerp(Quaternion(Vector3.RIGHT, q[1] + sin(t * 1.3) * .02) * Quaternion(Vector3.BACK, q[2]) * r, w))
# on steps and slopes each foot finds its own height: the hips come down to the lower foot, the other knee bends
func stand_on(C: Campus, z: float, dt: float):
	if leg.is_empty(): bones()
	var want := Vector2.ZERO; var k := 1. - smoothstep(1.6, 3., v)
	if k > 0.: for i in 2: var f: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("footL" if i == 0 else "footR")).origin; want[i] = clampf(C.floor_at(f.x, -f.z) - z, -.22, .22) * k
	ease_feet = ease_feet.lerp(want, minf(1., dt * 14.)); if absf(ease_feet.x) + absf(ease_feet.y) < .012: return
	var down := minf(0., minf(ease_feet.x, ease_feet.y)); skel.set_bone_pose_position(hip_bone, skel.get_bone_pose_position(hip_bone) + Vector3(0, down, 0))
	for i in 2:
		var up: float = ease_feet[i] - down; if up < .008: continue
		var s := "L" if i == 0 else "R"; var T := skel.find_bone("thigh" + s); var H := skel.find_bone("shin" + s); var F := skel.find_bone("foot" + s); var a := skel.get_bone_global_pose(T).origin; var c := skel.get_bone_global_pose(F).origin; var L0 := a.distance_to(c); var L1 := maxf(.3, L0 - up); var t: float = leg[0]; var h: float = leg[1]
		var knee := func(L: float) -> float: return PI - acos(clampf((t * t + h * h - L * L) / (2. * t * h), -1., 1.))
		var hip := func(L: float) -> float: return acos(clampf((t * t + L * L - h * h) / (2. * t * L), -1., 1.))
		var dk: float = knee.call(L1) - knee.call(L0); var dh: float = hip.call(L1) - hip.call(L0); skel.set_bone_pose_rotation(T, Quaternion(Vector3.RIGHT, -dh) * skel.get_bone_pose_rotation(T)); skel.set_bone_pose_rotation(H, Quaternion(Vector3.RIGHT, dk) * skel.get_bone_pose_rotation(H)); skel.set_bone_pose_rotation(F, Quaternion(Vector3.RIGHT, dh - dk) * skel.get_bone_pose_rotation(F))
